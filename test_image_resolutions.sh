#!/bin/zsh

# Image Resolution Performance Test Script
# Usage: ./test_image_resolutions.sh YOUR_RAPIDAPI_KEY [EXERCISE_ID]
#
# Example: ./test_image_resolutions.sh abc123xyz456 0001

if [ -z "$1" ]; then
  echo "❌ Error: API key required"
  echo "Usage: ./test_image_resolutions.sh YOUR_RAPIDAPI_KEY [EXERCISE_ID]"
  exit 1
fi

API_KEY="$1"
EXERCISE_ID="${2:-0001}"  # Default to exercise 0001 if not provided

echo "╔═══════════════════════════════════════════════════════════╗"
echo "║   ExerciseDB Image Resolution Performance Test           ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""
echo "Testing Exercise ID: $EXERCISE_ID"
echo "API Endpoint: exercisedb.p.rapidapi.com"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test 1080p
echo ""
echo "📊 Testing Resolution: 1080p"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
TIME_1080=$( { time curl -w "Download Size: %{size_download} bytes\nDownload Speed: %{speed_download} bytes/sec\nTotal Time: %{time_total}s\n" \
  -H "x-rapidapi-host: exercisedb.p.rapidapi.com" \
  -H "x-rapidapi-key: $API_KEY" \
  "https://exercisedb.p.rapidapi.com/image?resolution=1080&exerciseId=$EXERCISE_ID" \
  -o /tmp/test_1080.gif -s ; } 2>&1 )
echo "$TIME_1080"

# Test 720p
echo ""
echo "📊 Testing Resolution: 720p"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
TIME_720=$( { time curl -w "Download Size: %{size_download} bytes\nDownload Speed: %{speed_download} bytes/sec\nTotal Time: %{time_total}s\n" \
  -H "x-rapidapi-host: exercisedb.p.rapidapi.com" \
  -H "x-rapidapi-key: $API_KEY" \
  "https://exercisedb.p.rapidapi.com/image?resolution=720&exerciseId=$EXERCISE_ID" \
  -o /tmp/test_720.gif -s ; } 2>&1 )
echo "$TIME_720"

# Test 360p
echo ""
echo "📊 Testing Resolution: 360p"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
TIME_360=$( { time curl -w "Download Size: %{size_download} bytes\nDownload Speed: %{speed_download} bytes/sec\nTotal Time: %{time_total}s\n" \
  -H "x-rapidapi-host: exercisedb.p.rapidapi.com" \
  -H "x-rapidapi-key: $API_KEY" \
  "https://exercisedb.p.rapidapi.com/image?resolution=360&exerciseId=$EXERCISE_ID" \
  -o /tmp/test_360.gif -s ; } 2>&1 )
echo "$TIME_360"

# Summary
echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║                    📈 SUMMARY                             ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""
echo "File Sizes:"
ls -lh /tmp/test_*.gif 2>/dev/null | awk '{printf "  %-20s %10s\n", $9, $5}' | sed 's|/tmp/test_||g' | sed 's|.gif||g'

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "💡 Recommendation:"
echo "   • 1080p: Best quality, slowest (mobile data users may timeout)"
echo "   • 720p:  Good balance of quality and speed (RECOMMENDED)"
echo "   • 360p:  Fastest, lower quality (good for slow connections)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"  

# Cleanup
echo ""
echo "🧹 Cleaning up test files..."
rm -f /tmp/test_*.gif
echo "✅ Done!"
