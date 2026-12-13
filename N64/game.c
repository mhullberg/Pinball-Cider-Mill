#include "table.h"
typedef unsigned int u32;
typedef unsigned short u16;
#define REG(a) (*(volatile u32*)(a))
#define VI ((volatile u32*)0xa4400000)
#define SI ((volatile u32*)0xa4800000)
__asm__(".section .boot,\"ax\"\n.set noreorder\n.globl boot\nboot:\n"
"lui $sp,0x8040\naddiu $sp,$sp,-128\nla $gp,_gp\nlui $8,0x3000\nmtc0 $8,$12\nnop\nnop\nnop\njal game\nnop\n1: b 1b\nnop\n.text\n");
static u32 pad(void){
    volatile u32 *p=(volatile u32*)0xa0180000;
    for(int i=0;i<16;i++)p[i]=0;
    p[0]=0xff010401;p[1]=0xffffffff;p[2]=0xfe000000;p[15]=1;
    while(SI[6]&3){}
    SI[0]=0x180000;SI[4]=0x1fc007c0;
    while(SI[6]&3){}
    SI[0]=0x180000;SI[1]=0x1fc007c0;
    while(SI[6]&3){}
    return (p[0]&0xc000)?0:p[1]>>16;
}
static volatile u16 *fb;
static void box(int x,int y,int w,int h,u16 col){
    for(int j=y;j<y+h;j++)for(int i=x;i<x+w;i++)
        if((unsigned)i<320&&(unsigned)j<240)fb[j*320+i]=col;
}
static void circle(int x,int y,int r,u16 c){
    for(int j=-r;j<=r;j++)for(int i=-r;i<=r;i++)
        if(i*i+j*j<=r*r)box(x+i,y+j,1,1,c);
}
static void line(int x,int y,int dx,int dy,int r,u16 c){
    for(int i=0;i<=32;i++)circle(x+dx*i/32,y+dy*i/32,r,c);
}
#define GOLD 0xfe0b
#define ICE 0x67ff
#define MILK 0xfff3
#define RED 0xf94b
#define DARK 0x0089
#define FIELD 0x014d
#define X(x) (88+(int)((x)*9+0.5f))
#define Y(y) (228-(int)((y)*9+0.5f))
// 3 by 5 pixel lettering
static const u16 font[]={
075557,026227,071747,071717,055711,074717,074757,071111,075757,075717,
0,0,0,0,0,0,0,
025755,065656,074447,065556,074647,074644,074557,055755,072227,011157,055655,044447,057755,
057775,075557,075744,075577,075655,074717,072222,055557,055552,055775,055255,055722,071247};
static void text(int x,int y,const char *s,int k,u16 c){
    for(;*s;s++,x+=k*4){
        int b=*s==' '?0:font[*s-'0'];
        for(int i=0;i<15;i++)if(b&(1<<(14-i)))box(x+i%3*k,y+i/3*k,k,k,c);
    }
}
static void number(int x,int y,int n,int len,int k,u16 col){
    char s[7];s[len]=0;
    while(len){s[--len]='0'+n%10;n/=10;}
    text(x,y,s,k,col);
}
static int score,ball,active,flash,frame;
static float x,y,vx,vy,angle[2];
static float root(float a){float r;__asm__("sqrt.s %0,%1":"=f"(r):"f"(a));return r;}
static float clamp(float a,float b,float c){return a<b?b:a>c?c:a;}
static const float *bat(int side){int i=(int)(angle[side]+0.5f);return side?right[i]:left[i];}
static void contact(float px,float py,float radius,float sx,float sy,int pop){
    float dx=x-px,dy=y-py,d2=dx*dx+dy*dy;
    if(d2>=radius*radius||d2<0.000001f)return;
    float d=root(d2);dx/=d;dy/=d;
    x=px+dx*radius;y=py+dy*radius;
    float v=(vx-sx)*dx+(vy-sy)*dy;
    if(v>=0)return;
    float impulse=-1.65f*v;
    if(pop&&!flash){score+=POINTS;flash=11;impulse+=KICK;}
    vx+=dx*impulse;vy+=dy*impulse;
}
static void tick(u32 buttons){
    const float dt=1.0f/240;
    if(active){
        vy-=G*dt;x+=vx*dt;y+=vy*dt;
        if(x<WEST+R){x=WEST+R;vx=-vx*0.85f;}
        if(x>EAST-R){x=EAST-R;vx=-vx*0.85f;}
        if(y>TOP-R){y=TOP-R;vy=-vy*0.85f;}
        if(y<=DRAIN+R)active=0;
        contact(BX,BY,BR+R,0,0,1);
    }
    for(int side=0;side<2;side++){
        float prev=angle[side];
        angle[side]=clamp(prev+((buttons&(side?0x10:0x20))?12:-6)*57.29578f*dt,0,53);
        if(!active)continue;
        const float *f=bat(side);
        float u=clamp(((x-f[0])*f[2]+(y-f[1])*f[3])/9,0,1);
        float w=(angle[side]-prev)*4.18879f*(side?-1:1);
        contact(f[0]+f[2]*u,f[1]+f[3]*u,R+0.2f,-w*f[3]*u,w*f[2]*u,0);
        vx=clamp(vx,-34,34);vy=clamp(vy,-34,34);
    }
}
static void background(void){
    box(0,0,320,240,DARK);
    for(int i=0;i<320;i+=8)for(int j=0;j<240;j+=8)box(i,j,1,1,0x1191);
    box(91,13,139,221,0x3255);box(93,15,135,217,FIELD);
    for(int i=0;i<2;i++){
        int a=i?223:97;
        box(a-2,20,5,209,GOLD);box(a-1,20,2,209,MILK);
        for(int j=0;j<14;j++)circle(i?233:87,24+j*15,2,0x54a5);
    }
    box(96,19,129,4,GOLD);box(96,20,129,1,MILK);
    for(int i=0;i<15;i++)box(102+8*i,Y(DRAIN),4,1,RED);
    text(16,22,"PCM",5,GOLD);text(14,55,"PINBALL",2,MILK);
    text(14,69,"CIDER",2,MILK);text(14,83,"MILL",2,MILK);
    box(14,107,56,1,ICE);
    text(14,121,"SCORE",2,ICE);
    text(14,175,"BALL",2,ICE);
    text(249,23,"MILL",3,GOLD);text(249,43,"TEST",3,MILK);
    text(248,85,"L R",2,ICE);text(248,100,"FLIPPER",2,MILK);
    text(248,128,"D PAD",2,ICE);text(248,143,"NUDGE",2,MILK);
    text(248,171,"START",2,ICE);text(248,186,"RESET",2,MILK);
}
static void draw(void){
    box(100,24,121,199,FIELD);
    box(99,23,123,1,FIELD);box(99,24,1,199,GOLD);box(221,24,1,199,GOLD);
    box(96,22,129,1,GOLD);
    for(int i=0;i<15;i++)box(102+8*i,Y(DRAIN),4,1,RED);
    box(11,138,73,20,DARK);number(13,140,score,6,3,MILK);
    box(12,190,60,22,DARK);number(14,193,ball,1,3,GOLD);
    for(int i=0;i<2;i++){
        circle(i?233:87,24+((frame/4+13)%14)*15,2,0x54a5);
        circle(i?233:87,24+(frame/4%14)*15,2,GOLD);
        const float *f=bat(i);
        int px=X(f[0]),py=Y(f[1]),dx=X(f[0]+f[2])-px,dy=Y(f[1]+f[3])-py;
        line(px,py,dx,dy,3,0x2805);line(px,py,dx,dy,2,0x96c9);
        line(px,py-1,dx,dy,0,MILK);circle(px,py,2,GOLD);
    }
    int a=X(BX),b=Y(BY);
    circle(a,b,13,flash?MILK:GOLD);circle(a,b,11,DARK);circle(a,b,9,flash?GOLD:RED);
    number(a-5,b-2,POINTS,3,1,MILK);
    if(active){
        int px=X(x),py=Y(y);
        circle(px,py,3,MILK);circle(px,py,2,RED);circle(px-1,py-1,1,MILK);
    }else{
        text(130,131,ball==3?"GAME END":"A LAUNCH",2,GOLD);
        if(ball==3)text(130,147,"A REPLAY",2,MILK);
    }
}
void game(void){
    const u32 cfg[]={0x3202,0x200000,320,2,0,0x03e52239,525,0xc15,0xc150c15,0x006c02ec,0x002501ff,0xe0204,512,1024};
    for(int i=0;i<14;i++)if(i!=4)VI[i]=cfg[i];
    for(int i=0;i<2;i++){fb=(volatile u16*)(0xa0200000+i*0x40000);background();}
    u32 last=0;score=ball=active=frame=flash=0;angle[0]=angle[1]=0;
    for(;;){
        u32 buttons=pad(),press=buttons&~last;last=buttons;
        if((press&0x1000)||(!active&&(press&0x8000)&&ball==3)){ball=score=active=0;}
        if(!active&&((press&0x9000)||frame==60&&ball==0)){
            active=1;ball++;x=LX;y=LY;vx=VX;vy=VY;flash=0;
        }
        if(active){if(press&0x200)vx-=4.5f;if(press&0x100)vx+=4.5f;}
        if(flash)flash--;
        for(int i=0;i<4;i++)tick(buttons);
        u32 address=0x200000+((frame+1)&1)*0x40000;
        fb=(volatile u16*)(address|0xa0000000);draw();
        while(VI[4]>=480){}
        while(VI[4]<480){}
        VI[1]=address;frame++;
    }
}
