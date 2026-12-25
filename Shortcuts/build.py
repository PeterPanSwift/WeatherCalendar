"""Build and sign the on-device Shortcuts workflow using only macOS and Python 3."""
from pathlib import Path
import argparse
import plistlib
import subprocess
import tempfile
import uuid

parser = argparse.ArgumentParser()
parser.add_argument('--bundle', default='com.peter.WeatherCalendar')
parser.add_argument('--team', default='G4HL98LX6L')
parser.add_argument('--exclude-taiwan-holidays', action='store_true',
                    help='Exclude the exact calendar name 台灣節日 before counting and exporting.')
parser.add_argument('--check', action='store_true', help='Display dates and sources without importing.')
args = parser.parse_args()
actions = []
name = '檢查手帳行事曆' if args.check else '更新晴日手帳'
if args.exclude_taiwan_holidays:
    name += '（排除台灣節日）'
destination = Path(__file__).resolve().parent / (name + '.shortcut')


def uid():
    return str(uuid.uuid4()).upper()


def action(key, output, **params):
    params['UUID'] = uid()
    actions.append(dict(WFWorkflowActionIdentifier='is.workflow.actions.' + key,
                        WFWorkflowActionParameters=params))
    return dict(Type='ActionOutput', OutputName=output, OutputUUID=params['UUID'])


def field(kind, value):
    return dict(WFSerializationType=kind, Value=value)


def token(*parts):
    s, refs = '', {}
    for part in parts:
        if isinstance(part, str):
            s += part
        else:
            refs['{%d, 1}' % (len(s.encode('utf-16-le')) // 2)] = part
            s += '\ufffc'
    return field('WFTextTokenString', dict(string=s, attachmentsByRange=refs))


def ref(value):
    return field('WFTextTokenAttachment', value)


def text(*parts):
    return action('gettext', 'Text', WFTextActionText=token(*parts))


def record(**fields):
    # Let Shortcuts serialize each dictionary. Text interpolation alone would
    # break JSON on quotes, backslashes, newlines, or other user content.
    items = [dict(WFItemType=0, WFKey=token(k), WFValue=token(v)) for k, v in fields.items()]
    return action('dictionary', 'Dictionary',
                  WFItems=field('WFDictionaryFieldValue', dict(WFDictionaryFieldValueItems=items)))


def adjust(date, op, days=None):
    params = {} if days is None else dict(
        WFDuration=field('WFQuantityFieldValue', dict(Unit='days', Magnitude=str(days))))
    return action('adjustdate', 'Adjusted Date', WFDate=token(date), WFAdjustOperation=op, **params)


def iso(date):
    return action('format.date', 'Formatted Date', WFDate=token(date),
                  WFDateFormatStyle='ISO 8601', WFISO8601IncludeTime=True)


def each(source, make_record):
    group = uid()
    action('repeat.each', '', GroupingIdentifier=group, WFControlFlowMode=0, WFInput=ref(source))
    text(make_record(dict(Type='Variable', VariableName='Repeat Item')))
    result = action('repeat.each', 'Repeat Results', GroupingIdentifier=group, WFControlFlowMode=2)
    return action('text.combine', 'Combined Text', text=token(result),
                  WFTextSeparator='Custom', WFTextCustomSeparator=',', ShowWhenRun=False)


def weather(item, key):
    return action('properties.weather.conditions', 'Details of Weather Conditions',
                  WFContentItemPropertyName=key, WFInput=ref(item))


def forecast(item):
    return record(date=iso(weather(item, 'Date')), condition=weather(item, 'Condition'),
                  high=weather(item, 'High'), low=weather(item, 'Low'),
                  rain=weather(item, 'Precipitation Chance'))


def event(item):
    def detail(key):
        return action('properties.calendarevents', 'Details of Calendar Events',
                      WFContentItemPropertyName=key, WFInput=ref(item))
    return record(title=detail('Title'), start=iso(detail('Start Date')), end=iso(detail('End Date')),
                  calendar=detail('Calendar'))


def included_events(source):
    if not args.exclude_taiwan_holidays:
        return source

    # Compare the displayed calendar name, not a device-specific calendar ID.
    # Return the original event objects, so dates, titles and counts stay aligned.
    loop, branch = uid(), uid()
    action('repeat.each', '', GroupingIdentifier=loop, WFControlFlowMode=0, WFInput=ref(source))
    item = dict(Type='Variable', VariableName='Repeat Item')
    calendar = action('properties.calendarevents', 'Details of Calendar Events',
                      WFContentItemPropertyName='Calendar', WFInput=ref(item))
    label = text(calendar)
    action('conditional', '', GroupingIdentifier=branch, WFControlFlowMode=0,
           WFInput=dict(Type='Variable', Variable=ref(label)),
           WFCondition=4, WFConditionalActionString='台灣節日')
    action('nothing', '')
    action('conditional', '', GroupingIdentifier=branch, WFControlFlowMode=1)
    action('getvariable', 'Variable', WFVariable=ref(item))
    action('conditional', 'If Result', GroupingIdentifier=branch, WFControlFlowMode=2)
    return action('repeat.each', 'Repeat Results', GroupingIdentifier=loop, WFControlFlowMode=2)


now = dict(Type='CurrentDate')
started = iso(now)
today = adjust(now, 'Get Start of Day')
limit = adjust(today, 'Add', 7)
# Find Calendar Events requires a bounded Start Date. Include ongoing events
# starting before today, but send only those overlapping the requested week.
earliest = adjust(today, 'Subtract', 365)
filters = [
    dict(Property='Start Date', Operator=1003, Bounded=True, Removable=False,
         Values=dict(Date=ref(earliest), AnotherDate=ref(limit))),
    dict(Property='End Date', Operator=2, Removable=True, Values=dict(Date=ref(today))),
    dict(Property='Start Date', Operator=0, Removable=True, Values=dict(Date=ref(limit)))
]
events = action('filter.calendarevents', 'Calendar Events', WFContentItemLimitEnabled=False,
                WFContentItemInputParameter='Library',
                WFContentItemFilter=field('WFContentPredicateTableTemplate', dict(
                    WFActionParameterFilterPrefix=1, WFContentPredicateBoundedDate=True,
                    WFActionParameterFilterTemplates=filters)))
events = included_events(events)
count = action('count', 'Count', Input=ref(events), WFCountType='Items')

if args.check:
    def sources(source):
        group = uid()
        action('repeat.each', '', GroupingIdentifier=group, WFControlFlowMode=0, WFInput=ref(source))
        item = dict(Type='Variable', VariableName='Repeat Item')
        def detail(key):
            return action('properties.calendarevents', 'Details of Calendar Events',
                          WFContentItemPropertyName=key, WFInput=ref(item))
        date = action('format.date', 'Formatted Date', WFDate=token(detail('Start Date')),
                      WFDateFormatStyle='Custom', WFDateFormat='MM/dd HH:mm')
        text(date, '  ·  ', detail('Calendar'))
        result = action('repeat.each', 'Repeat Results', GroupingIdentifier=group, WFControlFlowMode=2)
        return action('text.combine', 'Combined Text', text=token(result),
                      WFTextSeparator='New Lines', ShowWhenRun=False)

    weekly = sources(events)
    action('nothing', '')
    same_day = action('filter.calendarevents', 'Calendar Events', WFContentItemLimitEnabled=False,
                    WFContentItemInputParameter='Library',
                    WFContentItemFilter=field('WFContentPredicateTableTemplate', dict(
                        WFActionParameterFilterPrefix=1, WFContentPredicateBoundedDate=True,
                        WFActionParameterFilterTemplates=[
                            dict(Property='Start Date', Operator=1002, Bounded=True, Removable=False, Values={})])))
    same_day = included_events(same_day)
    today_count = action('count', 'Count', Input=ref(same_day), WFCountType='Items')
    daily = sources(same_day)
    action('showresult', '', Text=token('今天開始  ·  ', today_count, ' 筆\n', daily,
                                       '\n\n手帳七天查詢  ·  ', count, ' 筆\n', weekly))
else:
    appointments = each(events, event)
    action('nothing', '')
    current = action('weather.currentconditions', 'Weather Conditions')
    live = record(condition=weather(current, 'Condition'), temperature=weather(current, 'Temperature'))
    daily = action('weather.forecast', 'Weather Conditions', WFWeatherForecastType='Daily')
    week = action('getitemfromlist', 'Item from List', WFItemSpecifier='Items in Range',
                  WFItemRangeStart='1', WFItemRangeEnd='7', WFInput=ref(daily))
    days = each(week, forecast)
    payload = text('{"started":"', started, '","current":', live, ',"days":[', days,
                   '],"eventCount":"', count, '","events":[', appointments, ']}')
    intent = 'ImportWeekIntent'
    actions.append(dict(WFWorkflowActionIdentifier=args.bundle + '.' + intent,
                        WFWorkflowActionParameters=dict(UUID=uid(), json=token(payload),
                            AppIntentDescriptor=dict(TeamIdentifier=args.team, BundleIdentifier=args.bundle,
                                                     Name='晴日手帳', AppIntentIdentifier=intent))))

workflow = dict(WFWorkflowName=name, WFWorkflowActions=actions,
                WFWorkflowIcon=dict(WFWorkflowIconGlyphNumber=59845, WFWorkflowIconStartColor=4274264319),
                WFWorkflowClientVersion='2600', WFWorkflowMinimumClientVersion=900,
                WFWorkflowMinimumClientVersionString='900', WFWorkflowImportQuestions=[],
                WFWorkflowTypes=[], WFWorkflowInputContentItemClasses=[], WFWorkflowOutputContentItemClasses=[])
with tempfile.TemporaryDirectory() as folder:
    source = Path(folder) / (name + '.shortcut')
    source.write_bytes(plistlib.dumps(workflow, fmt=plistlib.FMT_BINARY))
    signed = Path(folder) / 'signed.shortcut'
    subprocess.run(['shortcuts', 'sign', '-m', 'anyone', '-i', source, '-o', signed], check=True)
    destination.write_bytes(signed.read_bytes())
    print(destination, len(actions), 'actions')
