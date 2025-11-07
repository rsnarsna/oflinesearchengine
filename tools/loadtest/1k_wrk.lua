-- Simple wrk script to vary the query slightly
-- Use with wrk2 (supports -R rate limiting):
-- wrk -t4 -c200 -d60s -R1000 -s 1k_wrk.lua --latency http://localhost:8888

local counter = 0
request = function()
  counter = counter + 1
  local q = "test" .. (counter % 100)
  return wrk.format("GET", "/?q=" .. q .. "&format=json", {
    ["Host"] = "localhost:8888",
    ["User-Agent"] = "wrk2"
  })
end
