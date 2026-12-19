// Minimal headless libretro frontend. Input and video/audio callbacks only.
#include "libretro.h"
#include <stdio.h>
#include <string.h>
static int buttons;
static FILE *movie,*sound;
static unsigned pixels[1024*1024],w,h;
static bool env(unsigned c,void *d){
 if(c==RETRO_ENVIRONMENT_GET_SYSTEM_DIRECTORY){*(const char**)d="../Intellivision/vendor/jzintv-20200712-osx-sdl2/bin";return true;}
 return c==RETRO_ENVIRONMENT_SET_PIXEL_FORMAT;
}
static void video(const void *p,unsigned width,unsigned height,size_t pitch){
 if(!p||width*height>1024*1024)return;
 w=width;h=height;
 for(int i=0;i<h;i++)memcpy(pixels+i*w,(char*)p+i*pitch,w*4);
 if(movie)fwrite(pixels,4,w*h,movie);
}
static void audio(int16_t l,int16_t r){if(sound)fwrite(&l,2,1,sound);}
static void poll(void){}
static int16_t input(unsigned p,unsigned device,unsigned i,unsigned id){
 return p==0 && device==RETRO_DEVICE_JOYPAD && id<16 && (buttons>>id&1);
}
void boot(int capture){
 retro_set_environment(env);retro_set_video_refresh(video);retro_set_audio_sample(audio);
 retro_set_input_poll(poll);retro_set_input_state(input);retro_init();
 struct retro_game_info info={"dist/Lean60.rom",NULL,0,NULL};
 retro_load_game(&info);
 struct retro_system_av_info av;retro_get_system_av_info(&av);
 fprintf(stderr,"AV %f %f\n",av.timing.fps,av.timing.sample_rate);
 if(capture){movie=fopen("build/run.bgra","wb");sound=fopen("build/run.pcm","wb");}
}
void advance(int b){buttons=b;retro_run();}
int peek(int addr){return ((unsigned*)retro_get_memory_data(RETRO_MEMORY_SYSTEM_RAM))[addr];}
void snap(void){FILE *f=fopen("build/view.ppm","wb");fprintf(f,"P6\n%u %u\n255\n",w,h);
 for(int i=0;i<w*h;i++){putc(pixels[i]>>16,f);putc(pixels[i]>>8,f);putc(pixels[i],f);}fclose(f);}
