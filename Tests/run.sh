#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
echo '{"fXgs3F8RiTIrzgKEJA82NnbntbQTsm65QU+AnOMRBgE=":"FF8A00"}' > "$work/CalendarColors.json"
xcrun swiftc WeatherCalendar/Week.swift WeatherCalendar/CalendarTint.swift WeatherCalendar/WeekStore.swift Tests/WeekTests.swift -o "$work/test"
"$work/test"
