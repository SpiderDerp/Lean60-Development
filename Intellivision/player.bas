	REM 8.8 velocity, pixel position, Unity-scaled movement

read_input:	PROCEDURE
	move_x = 0
	want_jump = 0
	want_act = 0
	IF AUTOPLAY THEN GOSUB autoplay_input: RETURN
	IF CONT.LEFT THEN move_x = -1
	IF CONT.RIGHT THEN move_x = 1
	IF CONT.UP OR CONT.B0 THEN want_jump = 1
	IF CONT.B1 OR CONT.B2 THEN want_act = 1
	RETURN
	END

reset_player:	PROCEDURE
	#wx = SPAWN_TX * 8 + 2
	#wy = SPAWN_TY * 8
	xf = 0
	yf = 0
	#vx = 0
	#vy = 0
	grounded = 0
	grapple_on = 0
	grapple_miss = 0
	gun_cool = 0
	peak_fall = 0
	powerups = 0
	IF AUTOPLAY THEN
		powerups = 4
		auto_i = 0
		auto_left = 0
		auto_pad = 0
		auto_wp = 0
	END IF
	facing = 1
	act_held = 0
	coyote = 0
	cam_tx = 255
	cam_ty = 0
	RETURN
	END

apply_vx:	PROCEDURE
	IF #vx >= 0 THEN
		#t = xf + (#vx AND 255)
		xf = #t AND 255
		#wx = #wx + #vx / 256
		IF #t > 255 THEN #wx = #wx + 1
	ELSE
		#t = -#vx
		#wx = #wx - #t / 256
		IF xf < (#t AND 255) THEN
			#wx = #wx - 1
			xf = xf + 256 - (#t AND 255)
		ELSE
			xf = xf - (#t AND 255)
		END IF
	END IF
	RETURN
	END

apply_vy:	PROCEDURE
	IF #vy >= 0 THEN
		#t = yf + (#vy AND 255)
		yf = #t AND 255
		#wy = #wy + #vy / 256
		IF #t > 255 THEN #wy = #wy + 1
	ELSE
		#t = -#vy
		#wy = #wy - #t / 256
		IF yf < (#t AND 255) THEN
			#wy = #wy - 1
			yf = yf + 256 - (#t AND 255)
		ELSE
			yf = yf - (#t AND 255)
		END IF
	END IF
	RETURN
	END

player_solid_at:	PROCEDURE
	player_solid_at = 0
	l = #wx / 8
	r = (#wx + 6) / 8
	t = #wy / 8
	b = (#wy + 7) / 8
	FOR ty = t TO b
		FOR tx = l TO r
			GOSUB get_tile_rom
			GOSUB tile_solid
			IF tile_solid THEN player_solid_at = 1: RETURN
		NEXT
	NEXT
	RETURN
	END

update_player:	PROCEDURE
	IF game_state <> 1 THEN RETURN
	GOSUB read_input
	IF powerups AND 4 THEN GOSUB update_ship ELSE GOSUB update_normal
	IF gun_cool > 0 THEN gun_cool = gun_cool - 1
	IF grapple_on THEN
		#vx = #vx * 7 / 20
		#vy = #vy * 7 / 20
		GOSUB rope_constraint
	ELSE
		IF (powerups AND 4) = 0 THEN
			#vy = #vy + 14
			IF #vy > 512 THEN #vy = 512
		END IF
		IF #vy > 0 THEN
			peak_fall = peak_fall + 1
		END IF
	END IF
	IF grapple_miss THEN GOSUB anim_grapple_miss

	#save_x = #wx
	GOSUB apply_vx
	GOSUB player_solid_at
	IF player_solid_at THEN #wx = #save_x: xf = 0: #vx = 0

	was_air = 1
	IF grounded THEN was_air = 0
	#save_y = #wy
	GOSUB apply_vy
	GOSUB player_solid_at
	IF player_solid_at THEN
		IF #vy >= 0 THEN
			#wy = #save_y
			yf = 0
			#vy = 0
			grounded = 1
			coyote = 6
			IF was_air AND peak_fall >= 8 THEN GOSUB smash_breakables
			peak_fall = 0
		ELSE
			#wy = #save_y
			yf = 0
			#vy = 0
		END IF
	ELSE
		grounded = 0
		IF coyote THEN coyote = coyote - 1
	END IF

	IF #wy > MAP_H * 8 THEN GOSUB player_die: RETURN
	IF AUTOPLAY THEN GOTO skip_hurt
	tx = (#wx + 3) / 8
	ty = (#wy + 3) / 8
	GOSUB get_tile_rom
	GOSUB tile_hurt
	IF tile_hurt THEN GOSUB player_die: RETURN
skip_hurt:

	GOSUB follow_camera
	GOSUB draw_player_mob
	RETURN
	END

update_normal:	PROCEDURE
	IF move_x THEN
		facing = move_x
		#vx = #vx + move_x * 28
		IF #vx > 280 THEN #vx = 280
		IF #vx < -280 THEN #vx = -280
	ELSE
		IF #vx > 0 THEN #vx = #vx - 28: IF #vx < 0 THEN #vx = 0
		IF #vx < 0 THEN #vx = #vx + 28: IF #vx > 0 THEN #vx = 0
	END IF
	IF want_jump AND (grounded OR coyote) THEN
		#vy = -520
		grounded = 0
		coyote = 0
		GOSUB play_sfx_jump
	END IF
	IF want_act AND act_held = 0 THEN
		IF powerups AND 1 THEN GOSUB try_grapple
		IF powerups AND 2 THEN GOSUB try_fire_gun
	END IF
	act_held = want_act
	RETURN
	END

update_ship:	PROCEDURE
	#vy = #vy + 15
	IF #vy > 400 THEN #vy = 400
	IF move_x THEN
		facing = move_x
		#vx = move_x * 239
	ELSE
		#vx = 0
	END IF
	IF want_act OR want_jump THEN #vy = -273: GOSUB play_sfx_jump
	RETURN
	END

try_grapple:	PROCEDURE
	IF grapple_on THEN grapple_on = 0: RETURN
	IF grapple_miss THEN RETURN
	ghit = 0
	GOSUB ray_grapple
	IF ghit THEN
		grapple_on = 1
		#dx = grapple_ax - #wx
		#dy = grapple_ay - #wy
		GOSUB isqrt
		rope_len = rt
		IF rope_len < 16 THEN rope_len = 16
	ELSE
		grapple_miss = 18
		miss_len = 0
	END IF
	RETURN
	END

ray_grapple:	PROCEDURE
	REM Unity dirs: (facing,0.15), (facing,0.65), (facing,1.2), (facing*0.35,1)
	oxr = #wx + 5
	IF facing < 0 THEN oxr = #wx
	oyr = #wy + 1
	FOR ray = 0 TO 3
		IF ray = 0 THEN rdx = facing * 8: rdy = -1
		IF ray = 1 THEN rdx = facing * 8: rdy = -5
		IF ray = 2 THEN rdx = facing * 8: rdy = -10
		IF ray = 3 THEN rdx = facing * 3: rdy = -8
		FOR step = 1 TO 14
			tx = (oxr + rdx * step) / 8
			ty = (oyr + rdy * step) / 8
			GOSUB get_tile_rom
			GOSUB tile_solid
			IF tile_solid THEN
				grapple_ax = tx * 8 + 4
				grapple_ay = ty * 8 + 4
				ghit = 1
				step = 14
				ray = 3
			END IF
		NEXT
	NEXT
	RETURN
	END

rope_constraint:	PROCEDURE
	#dx = #wx - grapple_ax
	#dy = #wy - grapple_ay
	#n = #dx * #dx + #dy * #dy
	#t = rope_len
	#t = #t * rope_len
	IF #n <= #t THEN RETURN
	GOSUB isqrt
	IF rt < 1 THEN RETURN
	#wx = grapple_ax + #dx * rope_len / rt
	#wy = grapple_ay + #dy * rope_len / rt
	RETURN
	END

isqrt:	PROCEDURE
	rt = 0
	#t = 128
isqrt_bit:
	#n = rt + #t
	IF #n * #n <= (#dx * #dx + #dy * #dy) THEN rt = #n
	#t = #t / 2
	IF #t THEN GOTO isqrt_bit
	RETURN
	END

anim_grapple_miss:	PROCEDURE
	grapple_miss = grapple_miss - 1
	IF grapple_miss > 9 THEN miss_len = miss_len + 8 ELSE miss_len = miss_len - 8
	IF miss_len < 0 THEN miss_len = 0
	RETURN
	END

smash_breakables:	PROCEDURE
	tx = (#wx + 3) / 8
	ty = (#wy + 7) / 8
	GOSUB mark_break
	tx = tx + 1
	GOSUB mark_break
	tx = tx - 2
	GOSUB mark_break
	GOSUB redraw_background
	RETURN
	END

mark_break:	PROCEDURE
	GOSUB get_tile_rom
	IF tile_id <> 3 THEN RETURN
	FOR b = 0 TO break_count - 1
		#idx = VARPTR break_xy(0) + b * 2
		IF PEEK(#idx) = tx AND PEEK(#idx + 1) = ty THEN break_on(b) = 1
	NEXT
	RETURN
	END

player_die:	PROCEDURE
	GOSUB play_sfx_hurt
	deaths = deaths + 1
	GOSUB reset_level
	RETURN
	END

draw_player_mob:	PROCEDURE
	sx = #wx - #cam_x + 8
	sy = #wy - #cam_y + 8
	SPRITE 0, sx + VISIBLE, sy, SPR08 + SPR_YELLOW
	IF powerups AND 4 THEN SPRITE 0, sx + VISIBLE, sy, SPR09 + SPR_CYAN
	IF grapple_on THEN
		SPRITE 1, grapple_ax - #cam_x + 8 + VISIBLE, grapple_ay - #cam_y + 8, SPR15 + SPR_WHITE
		SPRITE 7, (#wx + grapple_ax) / 2 - #cam_x + 8 + VISIBLE, (#wy + grapple_ay) / 2 - #cam_y + 8, SPR15 + SPR_WHITE
	ELSE
		IF grapple_miss THEN
			mx = #wx + facing * miss_len
			my = #wy - miss_len / 2
			SPRITE 1, mx - #cam_x + 8 + VISIBLE, my - #cam_y + 8, SPR15 + SPR_WHITE
		ELSE
			SPRITE 1, 0
			SPRITE 7, 0
		END IF
	END IF
	RETURN
	END

try_fire_gun:	PROCEDURE
	IF gun_cool > 0 THEN RETURN
	GOSUB spawn_player_shot
	gun_cool = 15
	GOSUB play_sfx_shoot
	RETURN
	END
