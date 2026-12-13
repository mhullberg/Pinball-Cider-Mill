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
