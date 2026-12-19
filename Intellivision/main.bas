	REM Lean60 — faithful Intellivision port of Level.unity
	REM DATA/BITMAP live after the loop so they are never executed.

	OPTION MAP 2
	INCLUDE "constants.bas"
	INCLUDE "level_const.bas"
	INCLUDE "build_flags.bas"

	DIM obj_on(31)
	DIM break_on(32)
	DIM shot_act(3)
	DIM #shot_x(3)
	DIM #shot_y(3)
	DIM shot_vx(3)
	DIM shot_vy(3)
	UNSIGNED #wx, #wy, #cam_x, #cam_y, #idx, #w, #run_frames, #save_x, #save_y, #ch
	SIGNED #vx, #vy, #t, #n, #dx, #dy

	game_state = 0
	difficulty = 0
	deaths = 0
	#run_frames = 0
	timer_acc = 0
	time_left = 60
	powerups = 0
	auto_i = 0
	auto_left = 0
	auto_pad = 0

	WAIT
	GOSUB init_gfx

game_loop:
	IF game_state = 0 THEN GOSUB show_title
	IF game_state = 1 THEN GOSUB tick_play
	IF game_state = 2 THEN GOSUB show_win
	GOTO game_loop

	SEGMENT 1

show_title:	PROCEDURE
	CLS
	PRINT AT SCREENPOS(1, 1) COLOR CS_YELLOW,"I NEED TO FIND"
	PRINT AT SCREENPOS(3, 2) COLOR CS_YELLOW,"LEAN IN 60"
	PRINT AT SCREENPOS(2, 3) COLOR CS_YELLOW,"SECONDS BEFORE"
	PRINT AT SCREENPOS(1, 4) COLOR CS_YELLOW,"I DIE OF CARDIAC"
	PRINT AT SCREENPOS(4, 5) COLOR CS_YELLOW,"ARREST"
	PRINT AT SCREENPOS(1, 7) COLOR CS_WHITE,"INTELLIVISION"
	PRINT AT SCREENPOS(1, 8) COLOR CS_WHITE,"1 EASY   2 HARD"
	PRINT AT SCREENPOS(1, 10) COLOR CS_GREEN,"DISC MOVE  TOP JUMP"
	PRINT AT SCREENPOS(1, 11) COLOR CS_WHITE,"LOWER BTN POWER"
	IF AUTOPLAY THEN
		FOR n = 0 TO 40
			WAIT
		NEXT
		difficulty = 0
		GOSUB start_game
		RETURN
	END IF
title_release:
	WAIT
	IF CONT.KEY <> 12 THEN GOTO title_release
	IF CONT.BUTTON THEN GOTO title_release
title_wait:
	WAIT
	k = CONT.KEY
	IF k = 1 THEN difficulty = 0: GOSUB start_game: RETURN
	IF k = 2 THEN difficulty = 1: GOSUB start_game: RETURN
	IF CONT.BUTTON THEN difficulty = 0: GOSUB start_game: RETURN
	GOTO title_wait
	END

start_game:	PROCEDURE
	IF difficulty = 0 THEN GOSUB start_music_easy ELSE GOSUB start_music_hard
	game_state = 1
	deaths = 0
	#run_frames = 0
	time_left = 60
	timer_acc = 0
	portal_cd = 0
	GOSUB load_objects
	GOSUB reset_player
	GOSUB follow_camera
	GOSUB redraw_background
	RETURN
	END

reset_level:	PROCEDURE
	time_left = 60
	timer_acc = 0
	portal_cd = 0
	GOSUB reset_objects
	GOSUB reset_player
	GOSUB follow_camera
	GOSUB redraw_background
	RETURN
	END

tick_play:	PROCEDURE
	WAIT
	#run_frames = #run_frames + 1
	timer_acc = timer_acc + 1
	IF timer_acc >= 90 THEN
		timer_acc = 0
		time_left = time_left - 1
		IF time_left <= 0 THEN time_left = 0: GOSUB player_die
	END IF
	IF portal_cd > 0 THEN portal_cd = portal_cd - 1
	GOSUB update_player
	GOSUB update_objects
	GOSUB draw_hud
	RETURN
	END

hud_2dig:	PROCEDURE
	#BACKTAB(hud_at) = (16 + hud_n / 10) * 8 + hud_c
	#BACKTAB(hud_at + 1) = (16 + hud_n % 10) * 8 + hud_c
	RETURN
	END

draw_hud:	PROCEDURE
	PRINT AT SCREENPOS(0, 0) COLOR CS_WHITE,"T"
	hud_at = SCREENPOS(1, 0): hud_n = time_left: hud_c = CS_WHITE: GOSUB hud_2dig
	PRINT AT SCREENPOS(4, 0) COLOR CS_YELLOW,"D"
	hud_at = SCREENPOS(5, 0): hud_n = deaths: hud_c = CS_YELLOW: GOSUB hud_2dig
	IF powerups AND 1 THEN PRINT AT SCREENPOS(8, 0) COLOR CS_GREEN,"G" ELSE PRINT AT SCREENPOS(8, 0)," "
	IF powerups AND 2 THEN PRINT AT SCREENPOS(9, 0) COLOR CS_YELLOW,"U" ELSE PRINT AT SCREENPOS(9, 0)," "
	IF powerups AND 4 THEN PRINT AT SCREENPOS(10, 0) COLOR CS_CYAN,"S" ELSE PRINT AT SCREENPOS(10, 0)," "
	IF DEBUG THEN
		hud_at = SCREENPOS(12, 0): hud_n = #wx / 8: hud_c = CS_WHITE: GOSUB hud_2dig
		hud_at = SCREENPOS(15, 0): hud_n = #wy / 8: hud_c = CS_WHITE: GOSUB hud_2dig
	ELSE
		IF boss_show AND boss_alive THEN
			PRINT AT SCREENPOS(12, 0) COLOR CS_RED,"B"
			hud_at = SCREENPOS(13, 0): hud_n = boss_hp: hud_c = CS_RED: GOSUB hud_2dig
		ELSE
			PRINT AT SCREENPOS(12, 0),"    "
		END IF
	END IF
	IF DEBUG THEN GOSUB debug_sections
	RETURN
	END

debug_sections:	PROCEDURE
	k = CONT.KEY
	IF k = 3 THEN #wx = SPAWN_TX * 8 + 2: #wy = SPAWN_TY * 8: GOSUB warp_here
	IF k = 4 THEN #wx = SEC_B_TX * 8 + 2: #wy = SEC_B_TY * 8: GOSUB warp_here
	IF k = 5 THEN #wx = SEC_SHIP_TX * 8 + 2: #wy = SEC_SHIP_TY * 8: powerups = powerups OR 4: GOSUB warp_here
	IF k = 6 THEN #wx = SEC_C_TX * 8 + 2: #wy = SEC_C_TY * 8: boss_show = 1: GOSUB warp_here
	IF k = 7 THEN #wx = SEC_GUN_TX * 8 + 2: #wy = SEC_GUN_TY * 8: powerups = powerups OR 2: GOSUB warp_here
	IF k = 8 THEN #wx = WIN_TX * 8 + 2: #wy = WIN_TY * 8: GOSUB warp_here
	RETURN
	END

warp_here:	PROCEDURE
	xf = 0: yf = 0: #vx = 0: #vy = 0
	cam_tx = 255
	GOSUB follow_camera
	RETURN
	END

show_win:	PROCEDURE
	FOR c = 0 TO 7
		SPRITE c, 0
	NEXT
	WAIT
	CLS
	PLAY OFF
	GOSUB play_sfx_win
	sec = #run_frames / 60
	PRINT AT SCREENPOS(2, 2) COLOR CS_YELLOW,"YOU"
	PRINT AT SCREENPOS(6, 2) COLOR CS_YELLOW,"FOUND"
	PRINT AT SCREENPOS(12, 2) COLOR CS_YELLOW,"LEAN"
	PRINT AT SCREENPOS(4, 4) COLOR CS_YELLOW,"YOU WIN!"
	PRINT AT SCREENPOS(2, 6) COLOR CS_WHITE,"DEATHS"
	hud_at = SCREENPOS(9, 6): hud_n = deaths: hud_c = CS_WHITE: GOSUB hud_2dig
	PRINT AT SCREENPOS(2, 8) COLOR CS_WHITE,"TIME"
	hud_at = SCREENPOS(8, 8): hud_n = sec / 100: hud_c = CS_WHITE
	#BACKTAB(hud_at) = (16 + sec / 100) * 8 + CS_WHITE
	#BACKTAB(hud_at + 1) = (16 + ((sec / 10) % 10)) * 8 + CS_WHITE
	#BACKTAB(hud_at + 2) = (16 + (sec % 10)) * 8 + CS_WHITE
	IF difficulty = 0 THEN PRINT AT SCREENPOS(3, 10) COLOR CS_GREEN,"MODE EASY"
	IF difficulty = 1 THEN PRINT AT SCREENPOS(3, 10) COLOR CS_RED,"MODE HARD"
	PRINT AT SCREENPOS(2, 11) COLOR CS_GREEN,"KEYPAD START"
win_wait:
	WAIT
	IF AUTOPLAY THEN RETURN
	IF CONT.KEY <> 12 THEN game_state = 0: RETURN
	GOTO win_wait
	END

	INCLUDE "gfx.bas"
	INCLUDE "music.bas"
	INCLUDE "map.bas"
	INCLUDE "player.bas"
	INCLUDE "objects.bas"
	INCLUDE "autoplay.bas"
	INCLUDE "level_data.bas"
