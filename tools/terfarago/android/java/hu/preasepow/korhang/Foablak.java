package hu.preasepow.korhang;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.content.ClipData;
import android.content.Intent;
import android.database.Cursor;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Parcelable;
import android.provider.OpenableColumns;
import android.util.Base64;
import android.view.View;
import android.view.WindowInsets;
import android.view.WindowManager;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;
import java.io.ByteArrayInputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Térfaragó Androidra: ugyanazok a lapok, mint máshol, a telefonról töltve be. Fájlt választ, ment, küld és fogad.
 *  A csomag neve a régi maradt (korhang), mert csak így frissül a már telepített program, a projektekkel együtt. */
public class Foablak extends Activity {
    private static final String CIM = "https://appassets.androidplatform.net/";
    private static final int VALASZT = 1, MENT = 2;
    private static final Map<String, String> TIPUS = new HashMap<>();
    static {
        TIPUS.put("html", "text/html"); TIPUS.put("js", "text/javascript"); TIPUS.put("css", "text/css"); TIPUS.put("json", "application/json");
        TIPUS.put("wasm", "application/wasm"); TIPUS.put("woff2", "font/woff2"); TIPUS.put("ogg", "audio/ogg"); TIPUS.put("svg", "image/svg+xml"); TIPUS.put("txt", "text/plain");
    }
    private WebView lap;
    private ValueCallback<Uri[]> valaszto;
    private File keszul;
    private FileOutputStream iro;
    private String nev, fajta;
    /** Amit más alkalmazásból küldtek ide. A lap a sorszámával kéri el. */
    private final List<Uri> kapott = new ArrayList<>();
    private int atadva;

    @SuppressLint("SetJavaScriptEnabled")
    @Override protected void onCreate(Bundle elozo) {
        super.onCreate(elozo);
        lap = new WebView(this);
        lap.setBackgroundColor(0xffc6cac3);
        final FrameLayout keret = new FrameLayout(this);
        keret.setBackgroundColor(0xffc6cac3); keret.addView(lap); setContentView(keret);
        keret.setOnApplyWindowInsetsListener(new View.OnApplyWindowInsetsListener() {
            @Override public WindowInsets onApplyWindowInsets(View v, WindowInsets i) { szelek(v, i); return i; }
        });
        WebSettings b = lap.getSettings();
        b.setJavaScriptEnabled(true); b.setDomStorageEnabled(true); b.setMediaPlaybackRequiresUserGesture(false);
        b.setAllowFileAccess(false); b.setTextZoom(100);
        lap.addJavascriptInterface(new Hid(), "TerfaragoAndroid");
        lap.setWebViewClient(new WebViewClient() {
            @Override public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest k) {
                String cim = k.getUrl().toString();
                return cim.startsWith(CIM + "kapott/") ? kapottat(k.getUrl()) : cim.startsWith(CIM) ? sajat(k.getUrl().getPath()) : null;
            }
            // API 24-től létezik, a fordításhoz használt régebbi könyvtár még nem ismeri, ezért nincs rajta @Override.
            public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest k) {
                if (k.getUrl().toString().startsWith(CIM)) return false;
                try { startActivity(new Intent(Intent.ACTION_VIEW, k.getUrl())); } catch (Exception e) { uzen("Nincs böngésző a megnyitásához."); }
                return true;
            }
        });
        lap.setWebChromeClient(new WebChromeClient() {
            @Override public boolean onShowFileChooser(WebView v, ValueCallback<Uri[]> vissza, FileChooserParams p) {
                if (valaszto != null) valaszto.onReceiveValue(null);
                valaszto = vissza;
                boolean hang = p.getMode() == FileChooserParams.MODE_OPEN_MULTIPLE;
                Intent i = new Intent(Intent.ACTION_GET_CONTENT).addCategory(Intent.CATEGORY_OPENABLE).setType(hang ? "audio/*" : "*/*");
                i.putExtra(Intent.EXTRA_ALLOW_MULTIPLE, hang);
                try { startActivityForResult(i, VALASZT); return true; } catch (Exception e) { valaszto = null; uzen("Nem találok fájlválasztót."); return false; }
            }
        });
        teljes();
        if (elozo == null) atvesz(getIntent());
        lap.loadUrl(CIM + "index.html");
    }
    @Override protected void onNewIntent(Intent i) {
        super.onNewIntent(i); setIntent(i);
        if (atvesz(i)) lap.evaluateJavascript("window.kapottak&&kapottak()", null);
    }

    // Megosztás ide: hangfájlok vagy egy kivitt projekt egy másik alkalmazásból.
    private boolean atvesz(Intent i) {
        String m = i == null ? null : i.getAction(); int volt = kapott.size();
        synchronized (kapott) {
            if (Intent.ACTION_SEND.equals(m)) { Parcelable p = i.getParcelableExtra(Intent.EXTRA_STREAM); if (p instanceof Uri) kapott.add((Uri) p); }
            if (Intent.ACTION_SEND_MULTIPLE.equals(m)) { List<Parcelable> l = i.getParcelableArrayListExtra(Intent.EXTRA_STREAM); if (l != null) for (Parcelable p : l) if (p instanceof Uri) kapott.add((Uri) p); }
        }
        return kapott.size() > volt;
    }
    private WebResourceResponse kapottat(Uri cim) {
        try {
            Uri u; synchronized (kapott) { u = kapott.get(Integer.parseInt(cim.getLastPathSegment())); }
            // Csak más alkalmazás által átadott tartalmat olvas, a telefon fájljait útvonal alapján nem.
            if (!"content".equals(u.getScheme())) throw new IOException();
            return new WebResourceResponse("application/octet-stream", null, getContentResolver().openInputStream(u));
        } catch (Exception e) {
            return new WebResourceResponse("text/plain", "utf-8", 404, "Nincs ilyen", new HashMap<String, String>(), new ByteArrayInputStream(new byte[0]));
        }
    }
    private String neve(Uri u) {
        try (Cursor c = getContentResolver().query(u, new String[] { OpenableColumns.DISPLAY_NAME }, null, null, null)) { if (c != null && c.moveToFirst() && c.getString(0) != null) return c.getString(0); } catch (Exception e) { /* marad a cím vége */ }
        return u.getLastPathSegment() == null ? "hang" : u.getLastPathSegment();
    }

    private WebResourceResponse sajat(String ut) {
        String n = ut == null || ut.length() < 2 ? "index.html" : ut.substring(1);
        try {
            String t = TIPUS.get(n.substring(n.lastIndexOf('.') + 1));
            InputStream be = getAssets().open("web/" + n);
            boolean szoveg = t != null && (t.startsWith("text/") || t.equals("application/json"));
            return new WebResourceResponse(t == null ? "application/octet-stream" : t, szoveg ? "utf-8" : null, be);
        } catch (IOException e) {
            return new WebResourceResponse("text/plain", "utf-8", 404, "Nincs ilyen", new HashMap<String, String>(), new ByteArrayInputStream(new byte[0]));
        }
    }

    // A gombok ne kerüljenek a kamera kivágása alá, és a billentyűzet se takarja el, amit éppen írsz.
    private void szelek(View v, WindowInsets i) {
        int bal = 0, jobb = 0, lent = i.getSystemWindowInsetBottom();
        if (Build.VERSION.SDK_INT >= 28) try {
            Object k = WindowInsets.class.getMethod("getDisplayCutout").invoke(i);
            if (k != null) { bal = (Integer) k.getClass().getMethod("getSafeInsetLeft").invoke(k); jobb = (Integer) k.getClass().getMethod("getSafeInsetRight").invoke(k); }
        } catch (Exception ignored) { }
        // Ami ennél alacsonyabb, az nem billentyűzet, hanem a rendszer sávja.
        v.setPadding(bal, 0, jobb, lent > 100 * getResources().getDisplayMetrics().density ? lent : 0);
    }

    // Teljes képernyő: a rendszer sávjai csak húzásra jönnek elő.
    private void teljes() {
        if (Build.VERSION.SDK_INT >= 28) {
            WindowManager.LayoutParams p = getWindow().getAttributes();
            // 1 = a kamera kivágása mellé is rajzolhat (API 28).
            try { p.getClass().getField("layoutInDisplayCutoutMode").setInt(p, 1); getWindow().setAttributes(p); } catch (Exception ignored) { }
        }
        getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
            | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY);
    }
    @Override public void onWindowFocusChanged(boolean van) { super.onWindowFocusChanged(van); if (van) teljes(); }

    // Vissza gomb: előbb a nyitott ablakot zárja be, utána a háttérbe teszi a programot.
    @Override public void onBackPressed() {
        lap.evaluateJavascript("(()=>{const a=document.querySelector('#ablak');if(a&&a.open){a.close();return 1}return 0})()", new ValueCallback<String>() {
            @Override public void onReceiveValue(String v) { if (!"1".equals(v)) moveTaskToBack(true); }
        });
    }
    @Override protected void onDestroy() { lap.destroy(); super.onDestroy(); }

    @Override protected void onActivityResult(int mi, int eredmeny, Intent adat) {
        if (mi == VALASZT) {
            Uri[] l = null;
            if (eredmeny == RESULT_OK && adat != null) {
                ClipData c = adat.getClipData();
                if (c != null) { l = new Uri[c.getItemCount()]; for (int i = 0; i < l.length; i++) l[i] = c.getItemAt(i).getUri(); }
                else if (adat.getData() != null) l = new Uri[] { adat.getData() };
            }
            if (valaszto != null) valaszto.onReceiveValue(l);
            valaszto = null;
        } else if (mi == MENT) {
            if (eredmeny == RESULT_OK && adat != null && adat.getData() != null) masol(adat.getData()); else uzen("Nem mentettem el.");
        }
    }
    private void masol(final Uri hova) {
        final File f = keszul;
        new Thread(new Runnable() {
            @Override public void run() {
                try (InputStream be = new FileInputStream(f); OutputStream ki = getContentResolver().openOutputStream(hova)) {
                    byte[] t = new byte[65536]; int n; while ((n = be.read(t)) > 0) ki.write(t, 0, n);
                    ki.flush(); uzen("Elmentve.");
                } catch (Exception e) { uzen("Nem sikerült menteni."); }
                f.delete();
            }
        }).start();
    }
    private void uzen(final String t) {
        runOnUiThread(new Runnable() { @Override public void run() { lap.evaluateJavascript("uzen(" + org.json.JSONObject.quote(t) + ")", null); } });
    }

    /** A lap darabokban adja át a kész zenét, mert egyben nem férne át. */
    private class Hid {
        @JavascriptInterface public void kezd(String n, String f) throws IOException {
            nev = n.replaceAll("[\\\\/:*?\"<>|\\p{Cntrl}]", "_"); fajta = f; keszul = new File(getCacheDir(), "mentes.tmp"); iro = new FileOutputStream(keszul);
        }
        @JavascriptInterface public void darab(String d) throws IOException { iro.write(Base64.decode(d, Base64.DEFAULT)); }
        /** Elküldi a kész fájlt: a telefon saját listájából lehet választani, hová. */
        @JavascriptInterface public void kuld() throws IOException {
            iro.close();
            File m = Kiado.mappa(Foablak.this); File[] regi = m.listFiles(); if (regi != null) for (File f : regi) f.delete();
            final File f = new File(m, nev); if (!keszul.renameTo(f)) throw new IOException("Nem fér el a telefonon.");
            runOnUiThread(new Runnable() { @Override public void run() {
                Uri u = Kiado.cim(Foablak.this, f);
                Intent i = new Intent(Intent.ACTION_SEND).setType(Kiado.tipus(nev)).putExtra(Intent.EXTRA_STREAM, u).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                i.setClipData(ClipData.newUri(getContentResolver(), nev, u));
                try { startActivity(Intent.createChooser(i, "Küldés")); } catch (Exception e) { uzen("Nincs alkalmazás, amivel el lehetne küldeni."); }
            } });
        }
        /** Az új, még át nem vett fájlok: [{"nev": …, "ut": "kapott/0"}, …] */
        @JavascriptInterface public String kapott() {
            org.json.JSONArray l = new org.json.JSONArray();
            synchronized (kapott) { for (; atadva < kapott.size(); atadva++) try { l.put(new org.json.JSONObject().put("nev", neve(kapott.get(atadva))).put("ut", "kapott/" + atadva)); } catch (org.json.JSONException e) { /* kimarad */ } }
            return l.toString();
        }
        @JavascriptInterface public void vege() throws IOException {
            iro.close();
            runOnUiThread(new Runnable() { @Override public void run() {
                Intent i = new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType(fajta).putExtra(Intent.EXTRA_TITLE, nev);
                try { startActivityForResult(i, MENT); } catch (Exception e) { uzen("Nem találok mentőablakot."); }
            } });
        }
    }
}
