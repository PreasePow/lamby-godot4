// Térfaragó Windowsra: egyetlen exe. Magában hordja a programot, a saját gépen szolgálja ki,
// és külön ablakban nyitja meg az Edge-dzsel (ez minden Windows 10-en és 11-en ott van), vagy a Chrome-mal.
// Netet nem használ, és a gépen kívülről nem érhető el.
package main

import (
	"embed"
	"io/fs"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"sync/atomic"
	"time"
)

//go:embed all:web
var tartalom embed.FS

var tipus = map[string]string{".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8", ".css": "text/css; charset=utf-8",
	".json": "application/json", ".wasm": "application/wasm", ".bin": "application/octet-stream", ".woff2": "font/woff2", ".ogg": "audio/ogg", ".svg": "image/svg+xml", ".txt": "text/plain; charset=utf-8"}

// A böngésző, ami címsor nélküli ablakot tud nyitni.
func bongeszo() string {
	var helyek []string
	for _, m := range []string{"ProgramFiles(x86)", "ProgramFiles", "LocalAppData"} {
		if d := os.Getenv(m); d != "" {
			helyek = append(helyek, filepath.Join(d, "Microsoft", "Edge", "Application", "msedge.exe"), filepath.Join(d, "Google", "Chrome", "Application", "chrome.exe"))
		}
	}
	for _, n := range []string{"microsoft-edge", "google-chrome", "chromium"} {
		if p, h := exec.LookPath(n); h == nil {
			helyek = append(helyek, p)
		}
	}
	if s := os.Getenv("TERFARAGO_BONGESZO"); s != "" {
		helyek = append([]string{s}, helyek...)
	}
	for _, p := range helyek {
		if _, h := os.Stat(p); h == nil {
			return p
		}
	}
	return ""
}

func main() {
	web, _ := fs.Sub(tartalom, "web")
	// Mindig ugyanazon a kapun, mert a mentések ehhez a címhez tartoznak. Ha már fut, csak új ablakot nyit.
	const cim = "127.0.0.1:47815"
	hallgat, hiba := net.Listen("tcp", cim)
	fut := hiba != nil
	var utolso atomic.Int64
	utolso.Store(time.Now().Unix())
	if !fut {
		kezelo := http.HandlerFunc(func(v http.ResponseWriter, k *http.Request) {
			// Más weboldal ne tudjon belenézni: csak a saját címén válaszol.
			if k.Host != cim {
				http.Error(v, "", http.StatusForbidden)
				return
			}
			utolso.Store(time.Now().Unix())
			if k.URL.Path == "/el" {
				v.WriteHeader(http.StatusNoContent)
				return
			}
			nev := strings.TrimPrefix(k.URL.Path, "/")
			if nev == "" {
				nev = "index.html"
			}
			adat, h := fs.ReadFile(web, nev)
			if h != nil {
				http.NotFound(v, k)
				return
			}
			v.Header().Set("Content-Type", tipus[filepath.Ext(nev)])
			v.Header().Set("Cache-Control", "no-cache")
			v.Header().Set("X-Content-Type-Options", "nosniff")
			v.Write(adat)
		})
		go http.Serve(hallgat, kezelo)
	}
	oldal := "http://" + cim + "/"
	if b := bongeszo(); b != "" {
		// A mappa neve a régi maradt (Korhang), mert a korábbi változat projektjei ott vannak.
		mappa, _ := os.UserCacheDir()
		cmd := exec.Command(b, "--app="+oldal, "--user-data-dir="+filepath.Join(mappa, "Korhang"), "--no-first-run", "--no-default-browser-check", "--window-size=1360,860", "--autoplay-policy=no-user-gesture-required")
		kezdet := time.Now()
		if cmd.Start() == nil && !fut {
			cmd.Wait()
			// Rendes bezárás. Ha azonnal visszatért, egy már futó böngésző vette át az ablakot.
			if time.Since(kezdet) > 15*time.Second {
				return
			}
		}
	} else {
		exec.Command("rundll32", "url.dll,FileProtocolHandler", oldal).Start()
	}
	if fut {
		return
	}
	// Amíg az ablak él, a lap öt másodpercenként jelentkezik. Ha elhallgat, a program is kilép.
	utolso.Store(time.Now().Unix())
	for time.Now().Unix()-utolso.Load() < 90 {
		time.Sleep(3 * time.Second)
	}
}
