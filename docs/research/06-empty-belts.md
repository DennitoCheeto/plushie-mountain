# Why the belts were empty (spec 08d step 1, #240)

Playtest 05, points 3, 6 and 7. Measured by replaying a copy of the product owner's late spec 08c save headless
(never committed), 15 minutes, nothing bought, sampled every second.

## Two causes

1. **The rush** (spec 08b §3). After a machine grew or got a level, belts, lifts and pipe ran 4 times as fast for up
   to 8 s. At 1,920 px a second a belt is crossed in 3 s, so every belt flushed empty. At the normal speed the home
   belt (5,292 px) then needs about 45 s to fill again. Seen: home belt from 588 things to 47, 220 things a second
   home during the rush, then nothing for half a minute. This is also the "insanely fast" belt (point 6) and the
   income that goes down (point 7).
2. **A lift parked at a stop.** A loaded lift stayed where it was as long as anything waited there. The belt along
   that depth dripped onto the stop all the time, so the lift never left until its platform was full (grown to 506,
   and in the run up to 1,709). Meanwhile the other stops filled up, their belts stood and little came home. Full stops
   also made the platform grow again, which made the parking longer.

Why the checks missed it: the fill was an average over minutes while the belt had a motor, and a rush is full just
before it is empty. The bot's runs did not park a lift for this long.

## Fixes

- The rush is gone (spec 08d, choice 2A).
- A loaded lift takes what waits and goes on; it never stays for what trickles in.

## Before and after, same save, same 15 minutes

| | Before | After |
|---|---|---|
| Home belt, things on it (mean / lowest, 588 fit) | 472 / 41 | 555 / 473 |
| Seconds with under 100 things on the home belt | 42 | 0 |
| Seconds with nothing arriving (longest stretch) | 173 (13) | 32 (1) |
| Things home a second (mean) | 28.9 | 30.7 |
| Per minute, lowest and highest | 7 and 78 | 27 and 36 |
| Biggest load on a lift | 1,709 | 506 |
