package hu.preasepow.korhang;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.database.Cursor;
import android.database.MatrixCursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.OpenableColumns;
import java.io.File;
import java.io.FileNotFoundException;

/** A küldésre szánt fájlt adja át a kiválasztott alkalmazásnak. Csak a "kuldes" mappából ad, csak olvasásra, és csak annak, akinek a küldéskor engedélyt adtunk. */
public class Kiado extends ContentProvider {
    static final String HELY = "hu.preasepow.korhang.kiado";
    static File mappa(android.content.Context c) { File m = new File(c.getCacheDir(), "kuldes"); m.mkdirs(); return m; }
    static Uri cim(File f) { return new Uri.Builder().scheme("content").authority(HELY).appendPath(f.getName()).build(); }

    private File fajl(Uri u) throws FileNotFoundException {
        String n = u.getLastPathSegment();
        if (n == null || n.contains("/") || n.contains("..")) throw new FileNotFoundException();
        File f = new File(mappa(getContext()), n);
        if (!f.isFile()) throw new FileNotFoundException();
        return f;
    }
    @Override public boolean onCreate() { return true; }
    @Override public ParcelFileDescriptor openFile(Uri u, String mod) throws FileNotFoundException {
        if (!"r".equals(mod)) throw new FileNotFoundException("Csak olvasható.");
        return ParcelFileDescriptor.open(fajl(u), ParcelFileDescriptor.MODE_READ_ONLY);
    }
    @Override public Cursor query(Uri u, String[] mit, String a, String[] b, String c) {
        String[] o = mit == null ? new String[] { OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE } : mit;
        MatrixCursor k = new MatrixCursor(o, 1);
        try {
            File f = fajl(u); Object[] s = new Object[o.length];
            for (int i = 0; i < o.length; i++) s[i] = OpenableColumns.DISPLAY_NAME.equals(o[i]) ? f.getName() : OpenableColumns.SIZE.equals(o[i]) ? (Object) f.length() : null;
            k.addRow(s);
        } catch (FileNotFoundException e) { /* üres válasz */ }
        return k;
    }
    @Override public String getType(Uri u) { return tipus(u.getLastPathSegment()); }
    static String tipus(String n) {
        n = n == null ? "" : n.toLowerCase();
        return n.endsWith(".mp3") ? "audio/mpeg" : n.endsWith(".ogg") ? "audio/ogg" : n.endsWith(".wav") ? "audio/x-wav" : n.endsWith(".zip") ? "application/zip" : "application/octet-stream";
    }
    @Override public Uri insert(Uri u, ContentValues v) { throw new UnsupportedOperationException(); }
    @Override public int delete(Uri u, String a, String[] b) { throw new UnsupportedOperationException(); }
    @Override public int update(Uri u, ContentValues v, String a, String[] b) { throw new UnsupportedOperationException(); }
}
