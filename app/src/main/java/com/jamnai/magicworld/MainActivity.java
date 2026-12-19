package com.jamnai.magicworld;

import android.app.Activity;
import android.os.Bundle;
import android.content.Context;
import android.content.pm.PackageManager;
import android.Manifest;
import android.graphics.*;
import android.hardware.camera2.*;
import android.view.*;
import android.widget.*;
import java.util.*;

public class MainActivity extends Activity {
  private CameraDevice camera;
  private TextureView preview;
  private TextView status, levelText;
  private int xp=0, level=1, spell=0;
  private final String[] spells={"FIREBALL","ICE BLAST","LIGHTNING","HEAL"};
  private final String[] colors={"#FF6B35","#6EC6FF","#FFF176","#80CBC4"};
  private FrameLayout root;
  @Override public void onCreate(Bundle b){super.onCreate(b); getWindow().getDecorView().setSystemUiVisibility(5894|1024|512|4096); buildUI();}
  private void buildUI(){
    root=new FrameLayout(this); root.setBackgroundColor(Color.rgb(18,31,35));
    preview=new TextureView(this); preview.setAlpha(.22f); root.addView(preview,new FrameLayout.LayoutParams(-1,-1));
    preview.setSurfaceTextureListener(new TextureView.SurfaceTextureListener(){
      public void onSurfaceTextureAvailable(android.graphics.SurfaceTexture s,int w,int h){startCamera();}
      public void onSurfaceTextureSizeChanged(android.graphics.SurfaceTexture s,int w,int h){}
      public boolean onSurfaceTextureDestroyed(android.graphics.SurfaceTexture s){return true;}
      public void onSurfaceTextureUpdated(android.graphics.SurfaceTexture s){}
    });
    GameView game=new GameView(this); root.addView(game,new FrameLayout.LayoutParams(-1,-1));
    LinearLayout top=new LinearLayout(this); top.setPadding(22,12,22,8); top.setGravity(Gravity.CENTER_VERTICAL);
    top.setBackgroundColor(0x99081318);
    TextView title=label("JAMNAI  •  MAGIC WORLD",20,Color.WHITE); top.addView(title,new LinearLayout.LayoutParams(0, -2,1));
    levelText=label("LEVEL 1  •  XP 0/100",16,Color.YELLOW); top.addView(levelText);
    FrameLayout.LayoutParams tp=new FrameLayout.LayoutParams(-1,dp(58),Gravity.TOP); root.addView(top,tp);
    LinearLayout bottom=new LinearLayout(this); bottom.setPadding(14,8,14,12); bottom.setGravity(Gravity.CENTER);
    bottom.setBackgroundColor(0xAA081318);
    String[] actions={"CAST SPELL","EXPLORE","ANIMALS","VILLAGE"};
    for(int i=0;i<actions.length;i++){ final int n=i; Button bt=new Button(this); bt.setText(actions[i]); bt.setTextSize(11); bt.setOnClickListener(v->{if(n==0){xp+=25;if(xp>=100){level++;xp-=100;}levelText.setText("LEVEL "+level+"  •  XP "+xp+"/100");status.setText(spells[spell]+" CAST!");}else status.setText(new String[]{"","Exploring the enchanted world…","Lions • Tigers • Goblins","Village • Houses • City"}[n]);game.invalidate();}); bottom.addView(bt,new LinearLayout.LayoutParams(0,dp(54),1));}
    FrameLayout.LayoutParams bp=new FrameLayout.LayoutParams(-1,dp(76),Gravity.BOTTOM); root.addView(bottom,bp);
    status=label("Front camera ready • Choose a spell",14,Color.WHITE); status.setGravity(Gravity.CENTER);
    FrameLayout.LayoutParams sp=new FrameLayout.LayoutParams(-1,dp(40),Gravity.BOTTOM); sp.bottomMargin=dp(78); root.addView(status,sp);
    setContentView(root);
    if(checkSelfPermission(Manifest.permission.CAMERA)!=PackageManager.PERMISSION_GRANTED)requestPermissions(new String[]{Manifest.permission.CAMERA},7);
  }
  private TextView label(String s,int size,int color){TextView t=new TextView(this);t.setText(s);t.setTextSize(size);t.setTextColor(color);t.setShadowLayer(5,1,2,Color.BLACK);return t;}
  private int dp(int v){return (int)(v*getResources().getDisplayMetrics().density);}
  @Override public void onRequestPermissionsResult(int r,String[] p,int[] g){super.onRequestPermissionsResult(r,p,g);if(r==7&&g.length>0&&g[0]==0)startCamera();else if(status!=null)status.setText("Camera permission needed for camera view");}
  private void startCamera(){
    if(checkSelfPermission(Manifest.permission.CAMERA)!=PackageManager.PERMISSION_GRANTED||!preview.isAvailable())return;
    try{CameraManager m=(CameraManager)getSystemService(CAMERA_SERVICE);String id=null;for(String x:m.getCameraIdList()){CameraCharacteristics c=m.getCameraCharacteristics(x);Integer f=c.get(CameraCharacteristics.LENS_FACING);if(f!=null&&f==CameraCharacteristics.LENS_FACING_FRONT){id=x;break;}}if(id==null)return;
      String chosen=id;m.openCamera(chosen,new CameraDevice.StateCallback(){public void onOpened(CameraDevice c){camera=c;try{android.graphics.SurfaceTexture st=preview.getSurfaceTexture();st.setDefaultBufferSize(640,480);Surface sf=new Surface(st);CaptureRequest.Builder req=c.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW);req.addTarget(sf);c.createCaptureSession(Collections.singletonList(sf),new CameraCaptureSession.StateCallback(){public void onConfigured(CameraCaptureSession s){try{s.setRepeatingRequest(req.build(),null,null);}catch(Exception e){}}public void onConfigureFailed(CameraCaptureSession s){}},null);}catch(Exception e){}}
      public void onDisconnected(CameraDevice c){c.close();camera=null;}public void onError(CameraDevice c,int e){c.close();camera=null;}},null);
    }catch(Exception e){if(status!=null)status.setText("Camera unavailable • Game mode active");}
  }
  @Override protected void onPause(){super.onPause();if(camera!=null){camera.close();camera=null;}}
  class GameView extends View{
    Paint p=new Paint(3); Random rand=new Random(4); GameView(Context c){super(c);setLayerType(View.LAYER_TYPE_SOFTWARE,null);}
    void txt(Canvas c,String s,float x,float y,int size,int color){p.setColor(color);p.setTextSize(size);p.setTypeface(Typeface.create("sans-serif-condensed",Typeface.BOLD));p.setShadowLayer(4,2,2,Color.BLACK);c.drawText(s,x,y,p);p.clearShadowLayer();}
    protected void onDraw(Canvas c){super.onDraw(c);float w=getWidth(),h=getHeight();
      p.setShader(new LinearGradient(0,h*.48f,0,h,new int[]{0xff557d55,0xff244a36,0xff142d29},null,Shader.TileMode.CLAMP));c.drawRect(0,h*.48f,w,h,p);p.setShader(null);
      // distant mountains
      p.setColor(0xff344e4b);Path m=new Path();m.moveTo(0,h*.55f);m.lineTo(w*.18f,h*.30f);m.lineTo(w*.35f,h*.53f);m.lineTo(w*.58f,h*.27f);m.lineTo(w*.82f,h*.52f);m.lineTo(w,h*.35f);m.lineTo(w,h*.65f);m.close();c.drawPath(m,p);
      // village houses
      for(int i=0;i<5;i++){float x=w*(.08f+i*.19f),y=h*.58f;p.setColor(0xffd7b477);c.drawRect(x,y,x+dp(65),y+dp(48),p);p.setColor(0xff713d32);Path roof=new Path();roof.moveTo(x-dp(8),y);roof.lineTo(x+dp(32),y-dp(34));roof.lineTo(x+dp(73),y);roof.close();c.drawPath(roof,p);p.setColor(0xff3b2920);c.drawRect(x+dp(25),y+dp(20),x+dp(40),y+dp(48),p);}
      // magical portal
      p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(8);p.setColor(0xff70eaff);p.setShadowLayer(18,0,0,0xff00cfff);c.drawOval(w*.42f,h*.36f,w*.58f,h*.75f,p);p.clearShadowLayer();p.setStyle(Paint.Style.FILL);
      txt(c,"ENCHANTED VILLAGE",w*.04f,h*.22f,dp(17),Color.WHITE);
      txt(c,"🐯  TIGER",w*.12f,h*.78f,dp(18),0xffffd180);txt(c,"🦁  LION",w*.70f,h*.78f,dp(18),0xffffd180);txt(c,"👹  GOBLIN CAMP",w*.39f,h*.88f,dp(16),0xffffb3b3);
      txt(c,"Touch CAST SPELL to gain XP and level up",w*.28f,h*.94f,dp(12),Color.WHITE);
    }
  }
}
