 ' Lean60 for Intellivision. World coordinates are pixels, +Y down.
 ' Areas 0..3 are climb, flight, wind and Hisus. 4 wins and 5 retries.
 ' Vertical velocity uses eighths of a pixel per logic step.
 OPTION MAP 2
 SIGNED #vy,#dy,#vx,#sx,#sy,#mx,#my,#delta
 UNSIGNED #px,#py,#cx,#cy,#offset,#cell,#last,#stamp,#clock,#frames,#goal,#hook,#bullet,#enemy,#elapsed,#hazx,#hazy,#bolt,#aim,#broken
 MODE 0,0,0,0,0
 WAIT
 DEFINE 0,8,art
 WAIT
 DEFINE 8,8,art8
 WAIT
 DEFINE 16,8,art16
 WAIT
 DEFINE 24,8,art24
 WAIT
 DEFINE 32,8,extras
 WAIT
 rate=75: hz=50
 IF NTSC THEN rate=90: hz=60
menu:
 GOSUB hideall
 SOUND 0,0,0: SOUND 1,0,0: SOUND 2,0,0
 CLS
 MODE 0,15,15,15,15
 WAIT
 BORDER 0,0
 PRINT AT 21 COLOR 7,"I NEED TO FIND"
 PRINT AT 41 COLOR 6,"LEAN IN 60 SECONDS"
 PRINT AT 61 COLOR 7,"BEFORE I DIE OF"
 PRINT AT 81 COLOR 7,"CARDIAC ARREST"
 PRINT AT 122 COLOR 6,"1 EASY    2 HARD"
 PRINT AT 161 COLOR 7,"DISC   MOVE"
 PRINT AT 181 COLOR 7,"TOP    JUMP"
 PRINT AT 201 COLOR 7,"LOWER  POWER"
 SPRITE 0,1536+140,768+69,$85F
 DO: WAIT: LOOP UNTIL CONT=0
 DO
  WAIT
  choice=CONT.KEY
  IF CONT.B0 THEN choice=1
  IF CONT.B1 OR CONT.B2 THEN choice=2
 LOOP UNTIL choice=1 OR choice=2
 MODE 0,0,0,0,0
 WAIT
 CLS
 deaths=0
 #elapsed=0: #total=0
respawn:
 area=0: #px=44: #py=16: #vy=0: #vx=0
 power=0: hp=32: facing=0: rope=0: ground=0: buffer=0
 #bullet=0: #enemy=0: grace=0: tick=0: note=0: phase=0
 #clock=0: seconds=60: fracture=0: blink=0: sfx=0
 #broken=0: #bolt=0: cadence=0: pending=0: throwwait=0: rise=0
 #last=65535: held=0: oldtop=0: dirty=1: #stamp=FRAME
 GOSUB hideall
 WAIT
 #stamp=FRAME
cycle:
 WAIT
 #frames=FRAME-#stamp
 IF #frames<2 THEN IF rate=90 OR cadence<>2 THEN GOTO cycle
 cadence=cadence+1: IF cadence=3 THEN cadence=0
 #stamp=FRAME
 #elapsed=#elapsed+#frames
 IF #elapsed>=hz THEN #elapsed=#elapsed-hz: #total=#total+1
 #clock=#clock+#frames
 IF #clock>=rate THEN
  #clock=#clock-rate: seconds=seconds-1: dirty=1
  IF seconds=0 THEN GOTO died
 END IF
 tick=tick+1
 pad=CONT
 edges=(pad AND 224) AND (held XOR 255)
 held=pad AND 224
 IF pad=136 THEN GOTO menu
 IF pad=40 THEN
  DO: WAIT: LOOP UNTIL CONT=0
  GOTO died
 END IF
 ' Both side buttons together give $E0. Preserve the upper press edge
 ' if the player fires while jumping or rolls from fire to jump.
 IF (held=160 OR held=224) AND oldtop=0 THEN buffer=5
 oldtop=0: IF held=160 OR held=224 THEN oldtop=1
 action=0
 IF edges AND 64 THEN action=1
 #vx=0
 IF pad AND 2 THEN #vx=2: facing=0
 IF pad AND 8 THEN #vx=-2: facing=1
 IF area=2 AND #px<488 AND #py<792 THEN IF #vx>0 THEN #vx=3
 IF power=2 THEN
  #vx=-2
  IF action THEN #vy=-20: sfx=3
 ELSE
  IF buffer<>0 AND grace<>0 THEN #vy=-33: grace=0: buffer=0: sfx=5
 END IF
 IF buffer THEN buffer=buffer-1
 IF grace THEN grace=grace-1
 ' Keep a tap just before the hook pickup for up to 100 ms.
 IF power=0 AND area=0 AND #px>=272 AND #px<288 AND action THEN pending=4
 IF pending THEN pending=pending-1
 IF power=1 AND (action OR pending) THEN pending=0: GOSUB latch
 IF rope THEN GOSUB swing
 IF #vy<52 THEN #vy=#vy+2
 #px=#px+#vx
 IF #px<12 THEN #px=12
 IF area=3 AND #px>640 THEN #px=640
 IF #px>842 THEN #px=842
 IF area=0 THEN
  IF #py<300 AND #px>60 AND #px<80 THEN #px=60
  IF #px<20 THEN #px=20
 END IF
 IF area=2 AND #py<800 AND #px<25 THEN #px=25
 IF area=2 AND #px>620 THEN #px=620
 IF area=3 AND hp AND #px>477 THEN #px=477
 #goal=#py
 #py=#py+(#vy+68)/8-8
 IF #py<8 THEN #py=8: #vy=0
 ground=0
 #offset=(#py/8)*128+#px/8
 #cell=terrain(#offset)
 IF area<>3 THEN IF #cell=$80A OR terrain(#offset-128)=$80A THEN GOTO died
 ' Count the two outer foot pixels on the edges of a landing.
 IF #cell<>$807 AND #cell<>$813 AND #cell<>$846 THEN
  IF (#px AND 7)<3 THEN IF terrain(#offset-1)=$807 THEN #cell=$807
  IF (#px AND 7)>4 THEN IF terrain(#offset+1)=$807 THEN #cell=$807
 END IF
 IF #vy>=0 THEN
  IF #cell=$846 THEN #vy=-40: sfx=5
  IF area=3 AND #py<952 THEN #cell=0
  IF #cell=$807 OR #cell=$813 THEN
   IF #goal<=(#py AND $FFF8)+1 THEN
    IF #cell=$813 AND (#vy>=32 OR fracture) THEN
     fracture=1: #broken=#offset AND $FF80: sfx=4: #last=65535
    ELSE
     #py=#py AND $FFF8: #vy=0: ground=1: grace=3
    END IF
   END IF
  END IF
 END IF
 IF area=0 THEN GOSUB climb
 IF area=1 THEN GOSUB flight
 IF area=2 THEN GOSUB crossing
 IF area=3 THEN GOSUB fight
 IF area=4 THEN GOTO victory
 IF area=5 THEN GOTO died
 GOSUB render
 IF area=5 THEN GOTO died
 GOSUB soundtrack
 GOTO cycle

died:
 IF deaths<255 THEN deaths=deaths+1
 SOUND 2,530,12
 FOR i=1 TO 12
  WAIT
  SOUND 2,530+i*50,12-i
 NEXT
 GOTO respawn

climb: PROCEDURE
 IF #py>383 THEN area=5: RETURN
 IF power=0 AND #px>278 AND #px<304 AND #py<=220 AND #py>190 THEN power=1: dirty=1: sfx=4
 IF #px>532 AND power THEN power=0: rope=0: dirty=1
 IF #px>=828 AND #py>=262 THEN
  ' Portal D drops into the isolated spike chamber in the Unity scene.
  FOR i=0 TO 20
   SCREEN traproom,0,20,20,11,20
   SPRITE 0,592,275+i*3,$892
   SPRITE 7,592,275+i*3,$903
   WAIT
  NEXT
  area=5: RETURN
 END IF
 IF #px>=828 AND #py<=261 AND #py>232 THEN
  area=1: #px=803: #py=540: #vy=0: facing=1: dirty=1: sfx=6
 END IF
 END

latch: PROCEDURE
 IF rope THEN rope=0: #vy=-22: sfx=3: RETURN
 #hook=340
 IF #px>=344 THEN #hook=428
 IF #px>=432 THEN #hook=500
 IF #px+84>=#hook AND #px<#hook+24 THEN rope=1: #vy=-10: sfx=4
 END

swing: PROCEDURE
 ' Taut rope follows a parabolic approximation to the lower arc.
 #delta=#px-#hook
 IF ABS(#delta)>84 THEN rope=0: RETURN
 #dy=223-(#delta*#delta)/128
 IF #py>=#dy THEN
  #py=#dy: #vy=0
  IF #vx>0 THEN #vx=3
  IF #vx<0 THEN #vx=-3
 END IF
 END

flight: PROCEDURE
 IF #py>621 OR #py<420 THEN area=5: RETURN
 IF power=0 AND #px<=684 AND #px>660 AND #py>525 AND #py<=548 THEN power=2: #vy=-16: sfx=4
 IF #px<414 AND power=2 THEN
  power=0
  IF #py>536 AND #py<543 THEN #py=536: #vy=0
 END IF
 ' Catch the visible edge of portal B, even if the disc is already
 ' reversing. Start the wind section with feet on the landing.
 IF #px<=345 AND #py>504 AND #py<=541 THEN
  area=2: #px=25: #py=776: #vy=0: ground=1: grace=3: facing=0: dirty=1: fracture=0: sfx=6
 END IF
 END

crossing: PROCEDURE
 IF #py>=935 THEN area=5: RETURN
 IF #px<80 AND #py>890 AND #py<920 THEN
  area=3: #px=56: #py=948: #vy=0: facing=0: dirty=1: tick=0: sfx=6
 END IF
 END

fight: PROCEDURE
 IF #py>982 THEN area=5: RETURN
 IF power=0 AND #px>=74 AND #px<98 AND #py>920 THEN power=3: dirty=1: sfx=4
 ' Queue one slightly early trigger press while the last shot lands.
 IF action AND power=3 THEN throwwait=4
 IF throwwait THEN throwwait=throwwait-1
 IF power=3 AND throwwait<>0 AND #bullet=0 THEN
  throwwait=0
  #bullet=#px+4: ammo=24: shotdir=facing: shoty=#py-4: sfx=3
 END IF
 IF #bullet THEN
  IF shotdir THEN #bullet=#bullet-5 ELSE #bullet=#bullet+5
  ammo=ammo-1
  IF #bullet<6 OR #bullet>800 THEN ammo=0
  IF #bullet>=480 AND #bullet<600 AND hp THEN hp=hp-1: dirty=1: blink=3: ammo=0
  IF ammo=0 THEN #bullet=0
 END IF
 IF hp AND #px>338 THEN
  IF #enemy=0 AND (tick AND 15)=0 THEN
   #enemy=480: phase=phase+1: IF phase=3 THEN phase=0
   #aim=#py-4: #bolt=948
  END IF
  IF #enemy THEN
   #enemy=#enemy-3
   IF phase=0 AND #bolt>#aim THEN #bolt=#bolt-1
   #dy=ABS(#py-4-#bolt)
   IF ABS(#px-#enemy)<6 THEN
    IF #dy<6 THEN area=5
    IF phase=2 AND ABS(#dy-(480-#enemy)/4)<5 THEN area=5
   END IF
   IF #enemy<315 THEN #enemy=0
  END IF
 ELSE
  #enemy=0
 END IF
 IF hp=0 AND #px>594 AND #py>926 THEN area=4
 END

render: PROCEDURE
 #cx=0
 IF #px>76 THEN #cx=(#px-76)/8
 ' Stop the camera seesawing when the player reverses on each stair.
 IF area=0 AND #px>=144 AND #px<=184 THEN #cx=9
 IF area=0 AND #px>184 AND #px<244 THEN #cx=9+(#px-184)/5
 ' Look into the flight path instead of centering the auto-flying ship.
 IF power=2 THEN #cx=(#px-100)/8
 #cy=0
 IF #py>49 THEN #cy=(#py-49)/8
 ' Track the stair ascent without tracking every arc back down.
 IF area=0 AND #px>=80 AND #px<=275 THEN
  IF rise=0 THEN rise=35
  IF #py<rise*8+16 THEN rise=(#py-16)/8
  IF #py>rise*8+74 THEN rise=(#py-67)/8
  #cy=rise
 END IF
 ' Hold vertical framing across a normal jump, with room to see the next landing.
 IF area=0 AND #px>275 AND #px<550 THEN #cy=18
 IF area=0 AND #px>275 AND #py>226 THEN #cy=(#py-81)/8
 IF area=0 AND #px>=550 THEN #cy=23
 IF area=1 AND #py>492 AND #py<561 THEN #cy=60
 IF area=2 AND #py<800 THEN #cy=90
 IF area=2 AND #py>=861 THEN #cy=106
 IF #cy>113 THEN #cy=113
 IF area=3 THEN
  #cy=111
  IF #px>60 THEN #cx=(#px-60)/8
 END IF
 #offset=#cy*128+#cx
 IF #offset<>#last THEN
  IF area=3 THEN
   SCREEN arena,#cx,20,20,11,128
  ELSE
   SCREEN terrain,#offset,20,20,11,128
  END IF
  IF fracture AND area<>3 THEN
   IF #broken>=#cy*128 AND #broken<(#cy+11)*128 THEN
    #mx=68: IF area=0 THEN #mx=71
    #my=(#broken/128-#cy+1)*20
    FOR i=0 TO 7
     IF #mx+i>=#cx AND #mx+i<#cx+20 THEN #BACKTAB(#my+#mx+i-#cx)=0
     IF area=2 AND i=4 THEN EXIT FOR
    NEXT
   END IF
  END IF
  #last=#offset
 END IF
 #cx=#cx*8: #cy=#cy*8
 #sx=#px-#cx+4: #sy=#py-#cy+8
 avatar=16
 IF #vx<>0 AND (tick AND 4)<>0 THEN avatar=17
 IF ground=0 THEN avatar=18
 IF power=2 THEN avatar=19
 IF power=2 THEN
  SPRITE 0,#sx+512,#sy+256,$1911
 ELSE
  SPRITE 0,#sx+512,#sy+256+facing*1024,$802+avatar*8
 END IF
 IF power<>2 THEN SPRITE 7,#sx+512,#sy+256+facing*1024,$903 ELSE SPRITE 7,0
 SPRITE 1,0: SPRITE 2,0: SPRITE 3,0: SPRITE 4,0: SPRITE 5,0: SPRITE 6,0
 IF area=0 OR area=2 THEN GOSUB traps
 ' Show which anchor a fresh press will catch.
 IF power=1 AND rope=0 THEN
  #mx=340
  IF #px>=344 THEN #mx=428
  IF #px>=432 THEN #mx=500
  IF #mx>=#cx AND #mx<#cx+160 AND #px<#mx+24 THEN SPRITE 6,516+#mx-#cx,256+164-#cy,$8E7
 END IF
 IF rope THEN
  FOR i=1 TO 6
   #mx=#sx+((#hook-#px)*i+512)/8-64
   #my=#sy-((#py-156)*i)/8
   IF #my>10 AND #mx>3 THEN SPRITE i,#mx+512,#my+256,$8AF
  NEXT
 END IF
 IF area=3 THEN
  IF hp AND #cx>320 THEN
   bosscol=6
   IF #enemy=0 AND (tick AND 15)>=10 THEN bosscol=2
   IF blink THEN bosscol=7: blink=blink-1
   SPRITE 2,488-#cx+1536,952-#cy-16+768,$908+bosscol
   IF #cx>336 THEN SPRITE 3,504-#cx+1536,952-#cy-16+768+1024,$908+bosscol
  END IF
  IF #enemy AND #enemy>#cx AND #enemy<#cx+160 THEN
   SPRITE 4,#enemy-#cx+516,#bolt-#cy+268,$8CA
   IF phase=2 THEN SPRITE 5,#enemy-#cx+516,#bolt-#cy+268-(480-#enemy)/4,$8CA
  END IF
  IF #bullet AND #bullet>#cx AND #bullet<#cx+160 THEN SPRITE 1,#bullet-#cx+516,shoty-(#cy AND 255)+268,$8D6
 END IF
 IF area=5 THEN RETURN
 IF dirty THEN
  PRINT AT 0 COLOR 7,"TIME ",<2>seconds,"  D",<3>deaths,"       "
  IF area=0 THEN PRINT AT 14 COLOR 6,"CLIMB"
  IF power=1 THEN PRINT AT 14 COLOR 6,"HOOK "
  IF area=1 THEN PRINT AT 14 COLOR 6,"FLY"
  IF area=2 THEN PRINT AT 14 COLOR 6,"WIND"
  IF area=3 THEN PRINT AT 14 COLOR 6,"HP ",<2>hp
  IF area=3 AND power=0 THEN PRINT AT 14 COLOR 6,"GUN >"
  dirty=0
 END IF
 END

traps: PROCEDURE
 ' Projectiles and flyers share the same clipped coordinate and contact test.
 IF area=0 THEN
  IF #px<80 AND #py<310 THEN
   #hazx=24: #hazy=272-(tick AND 63)*3: mob=1: GOSUB hazard
   #hazx=56: #hazy=272-((tick+32) AND 63)*3: mob=2: GOSUB hazard
   #hazx=36: #hazy=304-((tick+16) AND 63)*3: mob=3: GOSUB hazard
  END IF
  IF #px>90 AND #px<244 THEN
   #hazx=168: #hazy=152+(tick AND 63)*3: mob=1: GOSUB hazard
  END IF
 ELSE
  IF #py<800 THEN
   #hazx=176: #hazy=730+ABS((tick AND 63)-32): mob=1: GOSUB hazard
   #hazx=280: #hazy=774-ABS(((tick+16) AND 63)-32): mob=2: GOSUB hazard
   #hazx=400: #hazy=774-ABS((tick AND 63)-32): mob=3: GOSUB hazard
   #hazx=560: #hazy=656+(tick AND 63)*2: mob=4: GOSUB hazard
  ELSE
   #hazx=632-(tick AND 127)*3: #hazy=899: mob=1: GOSUB hazard
  END IF
 END IF
 END

hazard: PROCEDURE
 #mx=#hazx-#cx: #my=#hazy-#cy
 IF #mx<0 OR #mx>159 OR #my<3 OR #my>86 THEN RETURN
 ' The small red bolt has a transparent two-pixel border.
 IF area=0 AND #hazx=168 THEN
  IF ABS(#px-#hazx)<4 AND ABS(#py-4-#hazy)<5 THEN area=5
 ELSE
  IF ABS(#px-#hazx)<5 AND ABS(#py-4-#hazy)<6 THEN area=5
 END IF
 IF area=2 AND mob<4 AND #py<800 THEN
  SPRITE mob,#mx+516,#my+268,$8B2
 ELSE
  SPRITE mob,#mx+516,#my+268,$8A2
 END IF
 END

hideall: PROCEDURE
 FOR i=0 TO 7
  SPRITE i,0
 NEXT
 END
soundtrack: PROCEDURE
 IF (tick AND 3)=0 THEN
  IF (tick AND 7)=0 THEN
  note=(note+1) AND 15
   SOUND 0,bass(note)*choice,8
   SOUND 1,lead((note+area*4) AND 15),6
  ELSE
   SOUND 0,bass(note)*choice,5
   SOUND 1,lead((note+area*4+choice) AND 15),4
  END IF
 END IF
 IF sfx THEN SOUND 2,60+sfx*35,11: sfx=sfx-1 ELSE SOUND 2,0,0
 END
lead:
 DATA 214,160,180,143,214,180,160,120,190,143,160,127,180,160,143,160
bass:
 DATA 428,428,285,214,360,360,270,180,320,214,160,214,381,285,254,285
victory:
 GOSUB hideall
 SOUND 0,0,0: SOUND 1,0,0: SOUND 2,0,0
 CLS
 MODE 0,15,15,15,15
 WAIT
 PRINT AT 43 COLOR 7,"YOU FOUND LEAN"
 PRINT AT 83 COLOR 6,"HISUS DEFEATED"
 PRINT AT 123 COLOR 7,"DEATHS ",<3>deaths
 PRINT AT 143 COLOR 7,"TIME   ",<2>(#total/60),":",<2>(#total%60)
 SPRITE 0,1536+80,512+9,$85F
 PRINT AT 202 COLOR 7,"PRESS TO REPLAY"
 IF choice=1 THEN PRINT AT 163 COLOR 7,"MODE   EASY" ELSE PRINT AT 163 COLOR 7,"MODE   HARD"
 SOUND 0,214,9: SOUND 1,160,8: SOUND 2,107,7
 FOR i=1 TO 45: WAIT: NEXT
 SOUND 0,0,0: SOUND 1,0,0: SOUND 2,0,0
 DO: WAIT: LOOP UNTIL CONT=0
 DO: WAIT: LOOP UNTIL CONT
 GOTO menu
 INCLUDE "tiles.bas"
 INCLUDE "world.bas"
