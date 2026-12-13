#include "hardware.h"
#include "trig.h"

__asm__(".section .rodata\n.balign 16\nsplash:\n.incbin \"build/splash.bin\"\ntable:\n.incbin \"build/table.bin\"\n.text\n");
extern const u32 splash[],table[];
#define AI ((volatile u32*)0xa4500000)
static int frame,clock60,score,wave,harvest,lights,bonus,paused,endDelay,cool,mode;
static int blink[3],strike[2],audioIndex;
static float tilt[2];
typedef struct {float x,y,u,v; int live;} Apple;
static Apple balls[3];
static const int anchors[3][2]={{120,63},{200,63},{160,98}};
static const int rails[][4]={
    {108,11,212,11},{80,39,108,11},{212,11,240,39},
    {80,39,80,144},{240,39,240,144},
    {80,144,90,166},{240,144,230,166},{90,166,126,190},{230,166,194,190},
    {102,126,116,149},{116,149,102,157},{102,157,102,126},
    {218,126,204,149},{204,149,218,157},{218,157,218,126}
};
enum { TITLE, PLAY, NEXT, OVER };
static float sn(int a){return sine[(a+360)%360];}
static float cs(int a){return sn(a+90);}
static float limit(float a,float lo,float hi){return a<lo?lo:a>hi?hi:a;}
static float root(float a){float r;__asm__("sqrt.s %0,%1":"=f"(r):"f"(a));return r;}

// Four monophonic voices, summed directly into the N64 audio DMA queue.
typedef struct {int phase,increment,env,decay;} Voice;
static Voice voices[4];
static void note(int n,int frequency,int volume,int decay){
    voices[n]=(Voice){0,frequency*4,volume,decay};
}
static void audio(void){
    static const int melody[]={330,494,659,494,392,587,740,587,440,659,784,659,392,494,587,294};
    if(frame%10==0&&!paused){
        int i=(frame/10)%16;
        int lead=melody[i];
        if((frame/160)%2)lead=melody[(i+4)%16];
        if((frame/320)%2)lead=lead*3/4;
        note(0,lead,1100,1);
        if(!(i%2))note(1,melody[i&12]/4,1700,1);
    }
    if(AI[3]&0x80000000)return;
    u32 addr=0x190000+(audioIndex++%3)*2048;
    volatile u32 *out=(volatile u32*)(addr|0xa0000000);
    for(int j=0;j<274;j++){
        int sample=0;
        for(int k=0;k<4;k++){
            Voice *v=voices+k;
            if(v->env<=0)continue;
            v->phase=(v->phase+v->increment)&65535;
            int t=v->phase-32768;
            sample+=(((t<0?-t:t)-16384)*v->env)>>14;
            v->env-=v->decay;
        }
        out[j]=((u32)(u16)sample)*65537u;
    }
    AI[0]=addr;AI[1]=274*4;AI[2]=1;
}
static void points(int n){score+=n;if(score>999999)score=999999;}
static void spawn(int i){
    balls[i]=(Apple){i==0?92:i==1?228:160,i==2?26:117,
        i==0?57+9*(wave-1):i==1?-64-7*(wave-1):wave==2?-81:81,i==2?28+6*(wave-1):-225,1};
}
static void launch(void){
    wave++;mode=PLAY;lights=bonus=cool=clock60=endDelay=0;
    for(int i=0;i<3;i++){blink[i]=0;spawn(i);}
    tilt[0]=tilt[1]=0;note(2,988,6500,2);
}
// Resolve a disc against a point or the closest point of a moving capsule.
static int hit(Apple *a,float x,float y,float radius,float u,float v,float boost){
    float dx=a->x-x,dy=a->y-y,rr=dx*dx+dy*dy;
    if(rr>=radius*radius||rr<0.000001f)return 0;
    float d=root(rr);dx/=d;dy/=d;
    a->x=x+radius*dx;a->y=y+radius*dy;
    float approach=(a->u-u)*dx+(a->v-v)*dy;
    if(approach>=0)return 0;
    float impulse=boost-1.78f*approach;
    a->u+=dx*impulse;a->v+=dy*impulse;
    return approach<-6;
}
static int segment(Apple *a,float x,float y,float dx,float dy,float r,float omega,float kick){
    float f=limit(((a->x-x)*dx+(a->y-y)*dy)/(dx*dx+dy*dy),0,1);
    dx*=f;dy*=f;
    return hit(a,x+dx,y+dy,r,-dy*omega,dx*omega,kick);
}
static void collide(Apple *a,Apple *b){
    float dx=a->x-b->x,dy=a->y-b->y,d2=dx*dx+dy*dy;
    if(d2>=100||d2<0.00001f)return;
    float d=root(d2);dx/=d;dy/=d;
    float half=(10-d)*0.5f;
    a->x+=dx*half;a->y+=dy*half;b->x-=dx*half;b->y-=dy*half;
    float q=0.95f*((a->u-b->u)*dx+(a->v-b->v)*dy);
    if(q<0){a->u-=q*dx;a->v-=q*dy;b->u+=q*dx;b->v+=q*dy;}
}
static void tick(u32 buttons){
    float omega[2];
    for(int s=0;s<2;s++){
        float old=tilt[s];
        tilt[s]=limit(old+((buttons&(s?16:32))?2.8f:-1.7f),0,51);
        omega[s]=(s?1:-1)*(tilt[s]-old)*4.1887902f;
    }
    for(int i=0;i<3;i++){
        Apple *a=balls+i;if(!a->live)continue;
        a->v+=158.0f/240;a->x+=a->u/240;a->y+=a->v/240;
        for(int j=0;j<15;j++){
            const int *p=rails[j];
            if(segment(a,p[0],p[1],p[2]-p[0],p[3]-p[1],j>=9?6.5f:7.5f,0,j>=9?58:0)&&j>=9){
                int s=j>=12;
                if(!strike[s]){points(25);strike[s]=9;note(2,523,4700,4);}
            }
        }
        for(int j=0;j<3;j++){
            if(hit(a,anchors[j][0],anchors[j][1],18,0,0,86)&&!blink[j]){
                blink[j]=10;lights|=1<<j;points(100);note(2,784+j*196,6900,3);
                if(lights==7){
                    lights=0;bonus=66;points(500);note(3,1568,5800,1);
                }
            }
        }
        for(int s=0;s<2;s++){
            int t=24-(int)tilt[s];
            if(segment(a,s?194:126,190,(s?-25:25)*cs(t),25*sn(t),8,omega[s],0)
                    &&omega[s]!=0)note(3,294,3800,3);
        }
        for(int j=0;j<i;j++)if(balls[j].live)collide(a,balls+j);
        float speed2=a->u*a->u+a->v*a->v;
        if(speed2>90000){float k=300/root(speed2);a->u*=k;a->v*=k;}
        if(a->y>216){
            a->live=0;harvest++;points(50);note(2,147,5400,2);
            if(harvest%3==0){points(250);note(3,659,5400,2);}
        }
    }
}
static void update(u32 buttons,u32 press){
    if(mode!=PLAY){
        if(press&(0x8000|0x1000)){
            if(mode!=NEXT){wave=score=harvest=0;}
            paused=0;launch();
        }
        return;
    }
    if(press&0x1000)paused=!paused;
    if(paused)return;
    clock60++;
    if(cool)cool--;
    if(bonus)bonus--;
    for(int i=0;i<3;i++)if(blink[i])blink[i]--;
    for(int i=0;i<2;i++)if(strike[i])strike[i]--;
    if(press&48)note(3,180,5200,9);
    if((press&0x300)&&!cool){
        for(int i=0;i<3;i++)balls[i].u+=(press&0x200)?-47:47;
        cool=24;
    }
    for(int i=0;i<4;i++)tick(buttons);
    if(!balls[0].live&&!balls[1].live&&!balls[2].live){
        if(++endDelay>45)mode=wave==3?OVER:NEXT;
    }
}
static void sprite(int x,int y){
    circle(x,y+1,5,0x3005);circle(x,y,5,MILK);circle(x,y,4,0xb005);
    circle(x-1,y-1,3,0xf84b);circle(x+1,y-1,2,0xf80b);
    box(x-2,y-3,2,2,0xffff);box(x,y-7,1,3,0x7205);
    box(x+1,y-7,3,2,0x9767);box(x+1,y-5,2,1,0x66c3);
}
static void gear(int x,int y,int angle){
    for(int i=0;i<12;i++){
        int a=angle+i*30;
        box(x+(int)(15*cs(a))-2,y+(int)(15*sn(a))-2,5,5,GOLD);
    }
    circle(x,y,14,0x93c5);circle(x,y,13,GOLD);circle(x,y,11,DARK);
    for(int i=0;i<6;i++){
        int a=angle+i*60;
        int dx=(int)(12*cs(a)),dy=(int)(12*sn(a));
        for(int j=3;j<=12;j++)box(x+dx*j/12-1,y+dy*j/12-1,3,3,GOLD);
    }
    circle(x,y,5,0xc3c1);circle(x,y,4,MILK);circle(x,y,2,DARK);
}
static void leaf(int s){
    int t=24-(int)tilt[s],x=s?194:126,dir=s?-1:1;
    for(int layer=0;layer<3;layer++)for(int i=0;i<=25;i++){
        int r=1+(i*(25-i))/46;
        int a=x+dir*(int)(i*cs(t)),b=190+(int)(i*sn(t));
        box(a,b-r-1+layer,2,2*(r+1-layer)+1,layer==0?GOLD:layer==1?0x3485:0x6685);
    }
    line(x,190,(int)(dir*25*cs(t)),(int)(25*sn(t)),0,0xd7cf);
    circle(x,190,4,GOLD);circle(x,190,3,DARK);circle(x-1,189,1,MILK);
}
static void copyScreen(const u32 *src){
    volatile u32 *dst=(volatile u32*)fb;
    for(int i=0;i<320*240/2;i+=4){
        dst[i]=src[i];dst[i+1]=src[i+1];dst[i+2]=src[i+2];dst[i+3]=src[i+3];
    }
}
static void restore(int x,int y,int width,int height){
    for(int j=y;j<y+height;j++){
        int pos=j*160+x/2;
        volatile u32 *dst=(volatile u32*)fb+pos;
        const u32 *src=table+pos;
        for(int i=0;i<width/2;i+=4){
            dst[i]=src[i];dst[i+1]=src[i+1];dst[i+2]=src[i+2];dst[i+3]=src[i+3];
        }
    }
}
static void draw(void){
    if(mode==TITLE){
        copyScreen(splash);
        text(102,198,"A  START  GAME",2,(frame/28)%2?GOLD:MILK);
        return;
    }
    static int loaded;
    if(loaded<2){copyScreen(table);loaded++;}
    else {
        restore(70,5,184,230);
        restore(12,118,48,12);
        restore(22,164,16,17);
    }
    number(13,119,score,6,2,MILK);
    number(24,165,wave,1,3,GOLD);text(38,172,"OF 3",1,MILK);
    for(int i=0;i<3;i++){
        int x=anchors[i][0],y=anchors[i][1];
        if(lights&(1<<i)){circle(x,y,11,GOLD);text(x-5,y-2,"100",1,DARK);}
        if(blink[i]){
            for(int j=0;j<8;j++){
                int r=29-blink[i],a=j*45+frame%45;
                circle(x+(int)(r*cs(a)),y+(int)(r*sn(a)),1,MILK);
            }
        }
        int c=(lights&(1<<i))?GOLD:0x224b;
        circle(270+14*i,166,5,c);circle(270+14*i,166,2,c==GOLD?MILK:DARK);
    }
    for(int s=0;s<2;s++){
        gear(s?210:110,214,(s?-1:1)*(clock60%360)*2+720);
        for(int j=0;j<3;j++)circle(s?246:74,24+18*((clock60/5+3*j)%11),1,j?ICE:MILK);
        if(strike[s])circle(s?214:106,148,3,MILK);
        leaf(s);
    }
    for(int i=0;i<3;i++){
        int level=harvest%3;
        if(harvest&&level==0&&(mode==NEXT||mode==OVER||endDelay))level=3;
        box(269,106-i*17,31,14,i<level?GOLD:0x224f);
        box(270,107-i*17,29,2,i<level?MILK:0x3315);
    }
    if(bonus||endDelay){
        box(122,129,77,21,DARK);
        text(126,134,endDelay?"CIDER 250":"ALL 3 500",2,GOLD);
    }
    for(int i=0;i<3;i++){
        Apple *a=balls+i;
        if(!a->live)continue;
        for(int j=4;j>0;j--)circle((int)(a->x-a->u*j/80),(int)(a->y-a->v*j/80),1,j>2?0x9a45:GOLD);
        sprite((int)a->x,(int)a->y);
    }
    if(paused||mode!=PLAY){
        box(93,81,134,70,GOLD);box(95,83,130,66,DARK);
        text(paused?125:107,95,paused?"PAUSED":mode==OVER?"GAME OVER":"WAVE DONE",3,MILK);
        text(113,124,paused?"START RESUME":mode==OVER?"A PLAY AGAIN":"A NEXT WAVE",2,GOLD);
    }
}
void game(void){
    const u32 cfg[]={0x3202,0x200000,320,2,0,0x03e52239,525,0xc15,0xc150c15,0x006c02ec,0x002501ff,0xe0204,512,1024};
    for(int i=0;i<14;i++)if(i!=4)VI[i]=cfg[i];
    AI[4]=2960;AI[5]=15;AI[2]=1;
    u32 last=0;mode=TITLE;frame=audioIndex=0;
    for(;;){
        u32 buttons=pad();
        update(buttons,buttons&~last);last=buttons;
        u32 addr=0x200000+((frame+1)&1)*0x40000;
        fb=(volatile u16*)(addr|0xa0000000);
        draw();audio();
        while(VI[4]>=480){}
        while(VI[4]<480){}
        VI[1]=addr;frame++;
    }
}
