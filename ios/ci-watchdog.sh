#!/bin/bash
# Used by .github/workflows/ios.yml. Logs how the Mac is doing every 10 seconds, and shuts the simulator down when it is about to freeze.
# A frozen Mac loses its whole log, so without this there is nothing to go on.
low=0
echo "memory: $(($(sysctl -n hw.memsize) / 1073741824)) GB, cores: $(sysctl -n hw.ncpu)"
for i in $(seq 200); do
  free=$(memory_pressure -Q | awk '/percentage/ {print int($NF)}')
  echo "$(date +%T) free ${free}% load $(sysctl -n vm.loadavg) $(sysctl -n vm.swapusage)"
  [ $((i % 6)) = 1 ] && ps -Ao rss,%cpu,etime,comm -m | head -9 | cut -c1-150
  if [ "${free:-100}" -lt 12 ]; then low=$((low + 1)); else low=0; fi
  if [ $low -ge 3 ] || [ "$i" -ge "${1:-90}" ]; then
    echo "STOPPING THE SIMULATOR: free ${free}%, after $((i * 10)) seconds"
    ps -Ao rss,%cpu,etime,comm -m | head -40 | cut -c1-150
    killall -9 xcodebuild; xcrun simctl shutdown all
    exit
  fi
  sleep 10
done
