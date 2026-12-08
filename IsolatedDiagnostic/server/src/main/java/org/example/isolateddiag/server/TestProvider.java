package org.example.isolateddiag.server;
import android.content.ContentProvider;
import android.content.ContentValues;
import android.database.Cursor;
import android.net.Uri;
import android.os.Binder;
import android.os.Bundle;
public final class TestProvider extends ContentProvider {
  private static final String CLIENT="org.example.isolateddiag.client";
  @Override public boolean onCreate(){return true;}
  @Override public Bundle call(String method,String arg,Bundle extras){
    getContext().enforceCallingPermission("org.example.isolateddiag.permission.TEST","test permission required");
    Bundle b=new Bundle();
    if(!"test".equals(method)){b.putString("status","unknown");return b;}
    int uid=Binder.getCallingUid();
    String caller=getCallingPackage();
    String[] owned=getContext().getPackageManager().getPackagesForUid(uid);
    boolean ownedClient=false;
    if(owned!=null) for(String p:owned) if(CLIENT.equals(p)) ownedClient=true;
    boolean ok=ownedClient && CLIENT.equals(caller) && extras!=null && CLIENT.equals(extras.getString("declared"));
    b.putString("status",ok?"allowed":"rejected");
    if(ok){b.putInt("number",12345);b.putInt("callerUid",uid);b.putInt("serverUid",android.os.Process.myUid());}
    return b;
  }
  @Override public Cursor query(Uri u,String[] p,String s,String[] a,String o){return null;}
  @Override public String getType(Uri u){return null;}
  @Override public Uri insert(Uri u,ContentValues v){throw new UnsupportedOperationException();}
  @Override public int update(Uri u,ContentValues v,String s,String[] a){throw new UnsupportedOperationException();}
  @Override public int delete(Uri u,String s,String[] a){throw new UnsupportedOperationException();}
}
