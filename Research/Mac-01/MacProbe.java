package com.dozingcatsoftware.vectorpinball.editor;
import javafx.application.*;
import javafx.scene.input.*;
import javafx.scene.control.*;
import javafx.animation.*;
import javafx.event.*;
import javafx.util.Duration;
import java.nio.file.*;
import com.dozingcatsoftware.vectorpinball.util.JSONUtils;
import java.awt.image.BufferedImage;
import javax.imageio.ImageIO;

public class MacProbe extends Application {
 Main app=new Main();
 EditorWindow w;
 interface Task {void run() throws Exception;}
 void after(int ms,Task f){
  var p=new PauseTransition(Duration.millis(ms));
  p.setOnFinished(e->{try{f.run();}catch(Throwable x){x.printStackTrace();System.exit(1);}});p.play();
 }
 void snap(String name)throws Exception{
  var img=w.stage.getScene().snapshot(null);
  int width=(int)img.getWidth(),height=(int)img.getHeight();
  var out=new BufferedImage(width,height,BufferedImage.TYPE_INT_RGB);
  int[] pixels=new int[width*height]; img.getPixelReader().getPixels(0,0,width,height,javafx.scene.image.PixelFormat.getIntArgbInstance(),pixels,0,width); out.setRGB(0,0,width,height,pixels,0,width);
  ImageIO.write(out,"png",Path.of(name+".png").toFile());
 }
 void open(String file)throws Exception{
  var prev=w;w=app.createWindow(null);
  w.loadFieldMap(JSONUtils.mapFromJSONString(Files.readString(Path.of(file))));
  if(prev!=null)prev.stage.hide();
  System.out.println("Opened "+file+" elements "+w.editableField.getElements().size());
 }
 void mouse(EventType<MouseEvent> type,double x,double y)throws Exception{
  var rx=FxCanvasRenderer.class.getDeclaredMethod("worldToPixelX",double.class);
  var ry=FxCanvasRenderer.class.getDeclaredMethod("worldToPixelY",double.class);
  rx.setAccessible(true);ry.setAccessible(true);
  var e=new MouseEvent(type,(double)rx.invoke(w.renderer,x),(double)ry.invoke(w.renderer,y),0,0,MouseButton.PRIMARY,1,false,false,false,false,true,false,false,false,false,false,null);
  if(type==MouseEvent.MOUSE_PRESSED)w.fieldCanvas.getOnMousePressed().handle(e);
  else if(type==MouseEvent.MOUSE_RELEASED)w.fieldCanvas.getOnMouseReleased().handle(e);
  else w.fieldCanvas.getOnMouseDragged().handle(e);
 }
 void edit(int x,int y,int score,String file)throws Exception{
  mouse(MouseEvent.MOUSE_PRESSED,x,y);mouse(MouseEvent.MOUSE_DRAGGED,17-x,33-y);mouse(MouseEvent.MOUSE_RELEASED,17-x,33-y);
  var root=w.stage.getScene().getRoot(); root.applyCss();root.layout();
  for(var n:root.lookupAll(".text-field"))if(n instanceof TextField f && f.getText().equals(""+score)){
   f.setText(""+(225-score));f.fireEvent(new ActionEvent()); break;
  }
  System.out.println(w.editableField.getElements().get(6).getProperty("position")+" score "+w.editableField.getElements().get(6).getProperty("score"));
  w.savedFilePath=Path.of(file);w.saveFile();
 }
 void click(String title){
  for(var n:w.stage.getScene().getRoot().lookupAll(".button"))if(n instanceof Button b && title.equals(b.getText())){b.fire();return;}
  throw new IllegalStateException(title);
 }
 void key(KeyCode code,boolean down) {
  w.fieldCanvas.fireEvent(new KeyEvent(down?KeyEvent.KEY_PRESSED:KeyEvent.KEY_RELEASED,"","",code,false,false,false,false));
 }
 void check(boolean ok){if(!ok)throw new AssertionError();}
 void edited(int n)throws Exception{
  if(n==1)key(KeyCode.Z,true);
  if(n==3){key(KeyCode.Z,false);key(KeyCode.SLASH,true);}
  if(n==5)key(KeyCode.SLASH,false);
  synchronized(w.field){
   com.dozingcatsoftware.vectorpinball.elements.FlipperElement l=w.field.getFieldElementById("left"),r=w.field.getFieldElementById("right");
   if(n==2||n==4||n==7){
    System.out.println("Left "+l.isFlipperEngaged()+" Right "+r.isFlipperEngaged());
    check(l.isFlipperEngaged()==(n==2)&&r.isFlipperEngaged()==(n==4));
   }
   if(w.field.getScore()==125){System.out.println("Edited score 125");after(100,()->{snap("edited-play");click("Stop Game");Platform.exit();});return;}
  }
  if(n==2||n==4)snap("flipper"+n);
  check(n<30);after(90,()->edited(n+1));
 }
 void poll(int n)throws Exception{
  synchronized(w.field){
   var balls=w.field.getBalls();
   System.out.println(n+" score "+w.field.getScore()+" balls "+balls.size()+" "+(balls.isEmpty()?"":balls.get(0).getPosition()));
  }
  if(n==5||n==11||n==24)snap("play"+n);
  if(n<26)after(100,()->poll(n+1));
  else {check(w.field.getScore()==100&&w.field.getBalls().isEmpty());click("Stop Game");open("edited.json");after(400,()->{click("Start Game");edited(0);});}
 }
 public void start(javafx.stage.Stage unused){
  after(50,()->{open("playable.json");after(700,()->{
   edit(8,16,100,"edited.json");
   open("edited.json");after(500,()->{
    w.editableField.selectElement(w.editableField.getElements().get(6));w.handleSelectionChange();
    snap("reopened");w.editableField.clearSelection();
    edit(9,17,125,"restored.json");
    open("restored.json");after(400,()->{click("Start Game");poll(0);});
   });
  });});
 }
}
