// The time for a sky's clouds, in seconds. FinaleGround moves it on. A sky that reads TIME has its light worked out
// again in every frame, for all that mirrors it, which costs a small card several milliseconds. This doesn't.
global uniform float finale_clock;
