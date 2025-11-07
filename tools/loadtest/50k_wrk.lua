-- wrk2 script used for high-rate testing with wrk2. Use wrk2's -R flag to fix rate.
-- Example:
-- wrk -t8 -c200 -d60s -R10000 -s 50k_wrk.lua --latency http://<host>:8888

local counter = 0
request = function()
  counter = counter + 1
  local q = "loadtest" .. (counter % 1000)
  return wrk.format("GET", "/?q=" .. q .. "&format=json", {
    ["User-Agent"] = "wrk2-loadtest"
  })
end
