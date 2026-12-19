	REM Portals, wind, bounce, flyers, spawners, gun, boss, win

read_object:	PROCEDURE
	#idx = VARPTR level_objects(0) + o * OBJ_STRIDE
	ot = PEEK(#idx)
	ox = PEEK(#idx + 1)
	oy = PEEK(#idx + 2)
	op = PEEK(#idx + 3)
	oe = PEEK(#idx + 4)
	RETURN
	END

load_objects:	PROCEDURE
	boss_alive = 0
	boss_hp = 0
	FOR o = 0 TO OBJ_COUNT - 1
		GOSUB read_object
		obj_on(o) = 1
		IF ot = 13 THEN
			boss_tx = ox
			boss_ty = oy
			boss_hp = 20
			boss_alive = 1
		END IF
	NEXT
	break_count = BREAK_MAX
	FOR b = 0 TO BREAK_MAX - 1
		break_on(b) = 0
	NEXT
	FOR s = 0 TO 3
		shot_act(s) = 0
	NEXT
	spawner_cd = 90
	fly_ang = 0
	boss_pat = 0
	boss_cd = 0
	boss_show = 0
	RETURN
	END

reset_objects:	PROCEDURE
	FOR o = 0 TO OBJ_COUNT - 1
		obj_on(o) = 1
	NEXT
	IF boss_hp < 1 THEN boss_hp = 20
	boss_alive = 1
	FOR b = 0 TO BREAK_MAX - 1
		break_on(b) = 0
	NEXT
	FOR s = 0 TO 3
		shot_act(s) = 0
	NEXT
	RETURN
	END

update_objects:	PROCEDURE
	GOSUB update_pickups
	GOSUB update_portals
	GOSUB update_wind
	GOSUB update_bounce
	GOSUB update_spawner
	GOSUB update_flyer
	GOSUB update_shots
	IF boss_alive THEN GOSUB update_boss
	GOSUB update_win
	RETURN
	END

near_player:	PROCEDURE
	near_player = 0
	ptx = (#wx + 3) / 8
	pty = (#wy + 3) / 8
	IF ABS(ox - ptx) <= 1 AND ABS(oy - pty) <= 1 THEN near_player = 1
	END

on_portal:	PROCEDURE
	on_portal = 0
	ptx = (#wx + 3) / 8
	pty = (#wy + 3) / 8
	IF ABS(ptx - ox) <= 1 AND ABS(oy - pty) <= 1 THEN on_portal = 1
	END

update_pickups:	PROCEDURE
	FOR o = 0 TO OBJ_COUNT - 1
		IF obj_on(o) = 0 THEN GOTO pickup_next
		GOSUB read_object
		GOSUB near_player
		IF near_player = 0 THEN GOTO pickup_next
		IF ot = 3 THEN powerups = powerups OR 1: obj_on(o) = 0
		IF ot = 4 THEN powerups = powerups OR 2: obj_on(o) = 0
		IF ot = 5 THEN powerups = powerups OR 4: obj_on(o) = 0
		IF ot = 10 THEN powerups = powerups AND 254
		IF ot = 11 THEN powerups = powerups AND 253
		IF ot = 12 THEN powerups = powerups AND 251
pickup_next:
	NEXT
	RETURN
	END

update_portals:	PROCEDURE
	IF portal_cd THEN RETURN
	FOR o = 0 TO OBJ_COUNT - 1
		GOSUB read_object
		IF ot <> 6 THEN GOTO portal_next
		GOSUB on_portal
		IF on_portal = 0 THEN GOTO portal_next
		IF op >= OBJ_COUNT THEN GOTO portal_next
		save_o = o
		IF save_o = C_PORTAL_0 THEN boss_show = 1
		IF save_o = C_PORTAL_1 THEN boss_show = 1
		o = op
		GOSUB read_object
		#wx = ox * 8 + 4
		IF oe > 127 THEN #wx = #wx - (256 - oe) ELSE #wx = #wx + oe
		#wy = oy * 8
		xf = 0
		yf = 0
		#vx = 0
		#vy = 0
		portal_cd = 24
		cam_tx = 255
		GOSUB follow_camera
		GOSUB play_sfx_portal
		o = save_o
		RETURN
portal_next:
	NEXT
	RETURN
	END

update_wind:	PROCEDURE
	ptx = (#wx + 3) / 8
	pty = (#wy + 3) / 8
	FOR o = 0 TO OBJ_COUNT - 1
		GOSUB read_object
		IF ot <> 7 THEN GOTO wind_next
		IF ABS(ox - ptx) < 6 AND ABS(oy - pty) < 4 THEN #vx = #vx + 12
wind_next:
	NEXT
	RETURN
	END

update_bounce:	PROCEDURE
	ptx = (#wx + 3) / 8
	pty = (#wy + 7) / 8
	FOR o = 0 TO OBJ_COUNT - 1
		GOSUB read_object
		IF ot <> 9 THEN GOTO bounce_next
		IF ox = ptx AND ABS(oy - pty) <= 1 THEN #vy = -480: grounded = 0
bounce_next:
	NEXT
	RETURN
	END

update_spawner:	PROCEDURE
	IF AUTOPLAY THEN RETURN
	IF ABS(ox) THEN ox = ox
	spawner_cd = spawner_cd - 1
	IF spawner_cd > 0 THEN RETURN
	spawner_cd = 90
	ptx = #wx / 8
	pty = #wy / 8
	FOR o = 0 TO OBJ_COUNT - 1
		GOSUB read_object
		IF ot <> 2 THEN GOTO spawn_next
		IF ABS(ox - ptx) > 14 OR ABS(oy - pty) > 10 THEN GOTO spawn_next
		GOSUB spawn_enemy_shot
spawn_next:
	NEXT
	RETURN
	END

spawn_enemy_shot:	PROCEDURE
	FOR s = 0 TO 3
		IF shot_act(s) = 0 THEN
			shot_act(s) = 2
			#shot_x(s) = ox * 8
			#shot_y(s) = oy * 8
			#dx = #wx - #shot_x(s)
			#dy = #wy - #shot_y(s)
			shot_vx(s) = #dx / 16
			shot_vy(s) = #dy / 16
			IF shot_vx(s) = 0 AND shot_vy(s) = 0 THEN shot_vx(s) = -2
			s = 4
		END IF
	NEXT
	RETURN
	END

spawn_player_shot:	PROCEDURE
	FOR s = 0 TO 3
		IF shot_act(s) = 0 THEN
			shot_act(s) = 1
			#shot_x(s) = #wx + 6
			#shot_y(s) = #wy + 2
			shot_vx(s) = facing * 4
			shot_vy(s) = 0
			s = 4
		END IF
	NEXT
	RETURN
	END

update_shots:	PROCEDURE
	FOR s = 0 TO 3
		IF shot_act(s) = 0 THEN SPRITE s + 2, 0: GOTO shot_next
		#shot_x(s) = #shot_x(s) + shot_vx(s)
		#shot_y(s) = #shot_y(s) + shot_vy(s)
		tx = #shot_x(s) / 8
		ty = #shot_y(s) / 8
		GOSUB get_tile_rom
		GOSUB tile_solid
		IF tile_solid THEN shot_act(s) = 0
		IF shot_act(s) = 1 THEN
			#dx = #shot_x(s) - #wx
			IF ABS(#dx) > 64 THEN shot_act(s) = 0
		END IF
		IF shot_act(s) = 2 THEN
			IF #shot_x(s) > #wx - 4 AND #shot_x(s) < #wx + 10 AND #shot_y(s) > #wy - 4 AND #shot_y(s) < #wy + 10 THEN
				shot_act(s) = 0
				GOSUB player_die
				RETURN
			END IF
		END IF
		IF shot_act(s) = 1 AND boss_alive THEN
			bx = boss_tx * 8
			by = boss_ty * 8
			IF #shot_x(s) > bx - 4 AND #shot_x(s) < bx + 24 AND #shot_y(s) > by - 8 AND #shot_y(s) < by + 24 THEN
				shot_act(s) = 0
				boss_hp = boss_hp - 1
				IF boss_hp <= 0 THEN boss_alive = 0
			END IF
		END IF
		sx = #shot_x(s) - #cam_x + 8
		sy = #shot_y(s) - #cam_y + 8
		SPRITE s + 2, sx + VISIBLE, sy, SPR12 + SPR_RED
shot_next:
	NEXT
	RETURN
	END

update_flyer:	PROCEDURE
	IF AUTOPLAY THEN RETURN
	fly_ang = fly_ang + 1
	IF fly_ang > 62 THEN fly_ang = 0
	GOSUB sin_fly
	ptx = #wx / 8
	pty = #wy / 8
	shown = 0
	FOR o = 0 TO OBJ_COUNT - 1
		GOSUB read_object
		IF ot <> 8 THEN GOTO fly_next
		IF ABS(ox - ptx) > 12 OR ABS(oy - pty) > 8 THEN GOTO fly_next
		fx = ox * 8
		fy = oy * 8 + fly_s
		IF fx > #wx - 6 AND fx < #wx + 10 AND fy > #wy - 6 AND fy < #wy + 10 THEN GOSUB player_die: RETURN
		IF shown = 0 THEN
			SPRITE 6, fx - #cam_x + 8 + VISIBLE, fy - #cam_y + 8, SPR10 + SPR_PINK
			shown = 1
		END IF
fly_next:
	NEXT
	IF shown = 0 THEN SPRITE 6, 0
	RETURN
	END

sin_fly:	PROCEDURE
	a = fly_ang
	IF a > 31 THEN a = 62 - a
	fly_s = a / 2 - 8
	END

update_boss:	PROCEDURE
	IF AUTOPLAY THEN RETURN
	IF boss_show = 0 THEN RETURN
	IF ABS((#wx / 8) - boss_tx) > 16 OR ABS((#wy / 8) - boss_ty) > 10 THEN RETURN
	SPRITE 5, boss_tx * 8 - #cam_x + 8 + VISIBLE + ZOOMX2, boss_ty * 8 - #cam_y + 8 + ZOOMY2, SPR11 + SPR_PURPLE
	boss_cd = boss_cd + 1
	IF boss_cd < 40 THEN RETURN
	boss_cd = 0
	ox = boss_tx
	oy = boss_ty
	IF boss_pat = 0 THEN GOSUB boss_burst: boss_pat = 1: RETURN
	IF boss_pat = 1 THEN GOSUB boss_fan: boss_pat = 2: RETURN
	GOSUB boss_volley
	boss_pat = 0
	RETURN
	END

boss_burst:	PROCEDURE
	GOSUB spawn_enemy_shot
	RETURN
	END

boss_fan:	PROCEDURE
	FOR s = 0 TO 2
		IF shot_act(s) = 0 THEN
			shot_act(s) = 2
			#shot_x(s) = boss_tx * 8
			#shot_y(s) = boss_ty * 8
			shot_vx(s) = -2
			shot_vy(s) = s - 1
		END IF
	NEXT
	RETURN
	END

boss_volley:	PROCEDURE
	FOR s = 0 TO 3
		IF shot_act(s) = 0 THEN
			shot_act(s) = 2
			#shot_x(s) = boss_tx * 8
			#shot_y(s) = boss_ty * 8 + s * 2
			shot_vx(s) = -3
			shot_vy(s) = 0
		END IF
	NEXT
	RETURN
	END

update_win:	PROCEDURE
	FOR o = 0 TO OBJ_COUNT - 1
		GOSUB read_object
		IF ot <> 14 THEN GOTO win_next
		GOSUB near_player
		IF near_player THEN
			game_state = 2
			GOSUB play_sfx_win
		END IF
win_next:
	NEXT
	RETURN
	END
