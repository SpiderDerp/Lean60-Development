	REM Packed 2-tiles/word map + incremental camera streaming

get_tile_rom:	PROCEDURE
	tile_id = 0
	IF tx < 0 OR ty < 0 OR tx >= MAP_W OR ty >= MAP_H THEN tile_id = 1: RETURN
	#idx = ty * MAP_STRIDE + tx / 2
	#w = PEEK(VARPTR level_tiles(0) + #idx)
	IF tx AND 1 THEN tile_id = #w / 256 ELSE tile_id = #w AND 255
	IF tile_id = 3 THEN GOSUB break_mask
	RETURN
	END

break_mask:	PROCEDURE
	IF break_count = 0 THEN RETURN
	FOR b = 0 TO break_count - 1
		IF break_on(b) THEN
			#idx = VARPTR break_xy(0) + b * 2
			IF PEEK(#idx) = tx AND PEEK(#idx + 1) = ty THEN tile_id = 0: RETURN
		END IF
	NEXT
	RETURN
	END

tile_solid:	PROCEDURE
	tile_solid = 0
	IF tile_id = 1 OR tile_id = 3 OR tile_id = 5 OR tile_id = 6 OR tile_id = 7 THEN tile_solid = 1
	END

tile_hurt:	PROCEDURE
	tile_hurt = 0
	IF tile_id = 2 OR tile_id = 4 THEN tile_hurt = 1
	END

poke_tile:	PROCEDURE
	#ch = 0
	IF tile_id = 1 THEN #ch = GRAM + 8 + CS_GREY
	IF tile_id = 2 THEN #ch = GRAM + 16 + CS_RED
	IF tile_id = 3 THEN #ch = GRAM + 24 + CS_TAN
	IF tile_id = 4 THEN #ch = GRAM + 32 + CS_ORANGE
	IF tile_id = 5 THEN #ch = GRAM + 40 + CS_BROWN
	IF tile_id = 6 THEN #ch = GRAM + 48 + CS_CYAN
	IF tile_id = 7 THEN #ch = GRAM + 56 + CS_GREEN
	#BACKTAB(row * 20 + col) = #ch
	RETURN
	END

redraw_background:	PROCEDURE
	SCROLL 0, 0, 0
	FOR row = 1 TO 11
		ty = cam_ty + row
		FOR col = 0 TO 19
			tx = cam_tx + col
			GOSUB get_tile_rom
			GOSUB poke_tile
		NEXT
	NEXT
	RETURN
	END

stream_col:	PROCEDURE
	FOR row = 1 TO 11
		ty = cam_ty + row
		tx = cam_tx + col
		GOSUB get_tile_rom
		GOSUB poke_tile
	NEXT
	RETURN
	END

stream_row:	PROCEDURE
	ty = cam_ty + row
	FOR col = 0 TO 19
		tx = cam_tx + col
		GOSUB get_tile_rom
		GOSUB poke_tile
	NEXT
	RETURN
	END

follow_camera:	PROCEDURE
	old_tx = cam_tx
	old_ty = cam_ty
	#t = #wx
	IF #t < 80 THEN #cam_x = 0 ELSE #cam_x = #t - 80
	#t = MAP_W * 8 - 160
	IF #cam_x > #t THEN #cam_x = #t
	#t = #wy
	IF #t < 48 THEN #cam_y = 0 ELSE #cam_y = #t - 48
	#t = MAP_H * 8 - 96
	IF #cam_y > #t THEN #cam_y = #t
	cam_tx = #cam_x / 8
	cam_ty = #cam_y / 8
	fine_x = #cam_x AND 7
	fine_y = #cam_y AND 7
	SCROLL fine_x, fine_y, 0
	IF old_tx = 255 THEN GOSUB redraw_background: RETURN
	IF cam_tx > old_tx THEN
		col = 19
		GOSUB stream_col
	ELSE
		IF cam_tx < old_tx THEN
			col = 0
			GOSUB stream_col
		END IF
	END IF
	IF cam_ty > old_ty THEN
		row = 11
		GOSUB stream_row
	ELSE
		IF cam_ty < old_ty THEN
			row = 1
			GOSUB stream_row
		END IF
	END IF
	RETURN
	END
