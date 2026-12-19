	REM Closed-loop ship steer plus recorded pad table in SEGMENT 3.
	REM Bits: 1=right 2=left 4=jump 8=action. No warp.

autoplay_input:	PROCEDURE
	ptx = (#wx + 3) / 8
	pty = (#wy + 3) / 8
	IF portal_cd = 23 THEN GOSUB auto_ported
	GOSUB auto_goal
	reached = 0
	IF auto_wp = 0 THEN
		IF ptx >= 102 AND pty <= 12 THEN reached = 1
	ELSE
		IF ABS(ptx - agx) <= 2 AND ABS(pty - agy) <= 2 THEN reached = 1
	END IF
	IF reached THEN
		IF auto_wp < 8 THEN auto_wp = auto_wp + 1
		GOSUB auto_goal
	END IF
	move_x = 0
	want_jump = 0
	want_act = 0
	IF ptx < agx THEN move_x = 1
	IF ptx > agx THEN move_x = -1
	IF pty >= agy THEN want_jump = 1
	RETURN
	END

auto_ported:	PROCEDURE
	IF auto_wp <= 1 THEN auto_wp = 2: RETURN
	IF auto_wp <= 3 THEN auto_wp = 4: RETURN
	auto_wp = 6
	RETURN
	END

auto_goal:	PROCEDURE
	IF auto_wp = 0 THEN agx = 104: agy = 8
	IF auto_wp = 1 THEN agx = 104: agy = 30
	IF auto_wp = 2 THEN agx = 41: agy = 48
	IF auto_wp = 3 THEN agx = 41: agy = 57
	IF auto_wp = 4 THEN agx = 3: agy = 117
	IF auto_wp = 5 THEN agx = 8: agy = 117
	IF auto_wp = 6 THEN agx = 75: agy = 165
	IF auto_wp = 7 THEN agx = 75: agy = 171
	IF auto_wp >= 8 THEN agx = 75: agy = 171
	RETURN
	END

	REM Generated spawn-to-cup ship route (controller only).
	SEGMENT 3

auto_script:
	DATA 72,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 2,5
	DATA 37,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 1,5
	DATA 20,1
	DATA 84,0
	DATA 1,4
	DATA 36,0
	DATA 1,4
	DATA 37,0
	DATA 1,4
	DATA 36,0
	DATA 1,4
	DATA 79,0
	DATA 18,4
	DATA 68,6
	DATA 37,2
	DATA 1,6
	DATA 36,2
	DATA 1,6
	DATA 36,2
	DATA 1,6
	DATA 37,2
	DATA 1,6
	DATA 36,2
	DATA 1,6
	DATA 37,2
	DATA 1,6
	DATA 36,2
	DATA 1,6
	DATA 36,2
	DATA 1,6
	DATA 37,2
	DATA 1,6
	DATA 36,2
	DATA 1,6
	DATA 37,2
	DATA 2,6
	DATA 30,2
	DATA 7,0
	DATA 1,4
	DATA 36,0
	DATA 1,4
	DATA 37,0
	DATA 1,4
	DATA 36,0
	DATA 1,4
	DATA 36,0
	DATA 1,4
	DATA 37,0
	DATA 1,4
	DATA 79,0
	DATA 18,4
	DATA 8,5
	DATA 7,4
	DATA 104,0
	DATA 1,4
	DATA 36,0
	DATA 1,4
	DATA 37,0
	DATA 1,4
	DATA 36,0
	DATA 1,4
	DATA 3,0
	DATA 34,1
	DATA 42,0
	DATA 18,4
	DATA 23,5
	DATA 37,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 2,5
	DATA 37,1
	DATA 1,5
	DATA 36,1
	DATA 1,5
	DATA 37,1
	DATA 1,5
	DATA 16,1
	DATA 9,5
	DATA 5,4
	DATA 36,0
	DATA 1,4
	DATA 36,0
	DATA 1,4
	DATA 37,0
	DATA 1,4
	DATA 36,0
	DATA 1,4
	DATA 37,0
	DATA 1,4
	DATA 78,0
	DATA 0,0
