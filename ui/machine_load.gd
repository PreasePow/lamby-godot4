class_name MachineLoad
extends RefCounted
## Megméri, mennyit használ a játék a processzorból és a memóriából, szálanként is.
## Külön szálon dolgozik, másodpercenként egyszer, hogy ne akassza a képet. Csak a teljes FPS-mérő indítja el.
## Androidon és Linuxon a /proc adataiból számol, Windowson egy háttérben futó PowerShell kérdezi le.

## Ennyi százalék fölött számít dolgozónak egy szál (100% = egy teljes processzormag).
const BUSY := 3.0
const WINDOWS_SCRIPT := "$ErrorActionPreference='SilentlyContinue';while($true){$p=Get-Process -Id %d;if(!$p){exit};$l='M '+[long]($p.WorkingSet64/1024);foreach($t in $p.Threads){$l+=' '+$t.Id+':'+[long]$t.TotalProcessorTime.TotalMilliseconds};[Console]::Out.WriteLine($l);[Console]::Out.Flush();Start-Sleep -Milliseconds 1000}"

var _thread: Thread
var _lock := Mutex.new()
var _running := false
var _helper := 0
var _result := {}
# Az előző mérés: szál → elhasznált processzoridő ezredmásodpercben.
var _before := {}
var _before_tick := 0


func start() -> void:
	if _running:
		return
	_running = true
	_before.clear()
	_result = {}
	_thread = Thread.new()
	_thread.start(_watch_windows if OS.get_name() == "Windows" else _watch_proc)


func stop() -> void:
	if not _running:
		return
	_lock.lock()
	_running = false
	var helper := _helper
	_lock.unlock()
	if helper > 0:
		OS.kill(helper)
	_thread.wait_to_finish()
	_thread = null
	_helper = 0


## Az utolsó mérés: "threads" (dolgozó szálak százaléka, csökkenő sorban), "count" (összes szál),
## "cpu" (százalék, 100 = egy mag), "ram" (MB). Üres, amíg nincs két minta.
func latest() -> Dictionary:
	_lock.lock()
	var copy := _result.duplicate()
	_lock.unlock()
	return copy


func _alive() -> bool:
	_lock.lock()
	var alive := _running
	_lock.unlock()
	return alive


func _watch_proc() -> void:
	var folder := "/proc/%d" % OS.get_process_id()
	while _alive():
		var output := []
		OS.execute("sh", ["-c", "grep VmRSS %s/status; cat %s/task/*/stat" % [folder, folder]], output)
		_take(parse_proc(output[0] if not output.is_empty() else ""))
		for i in 10:
			if not _alive():
				return
			OS.delay_msec(100)


func _watch_windows() -> void:
	var pipe := OS.execute_with_pipe("powershell.exe", ["-NoProfile", "-NonInteractive", "-Command", WINDOWS_SCRIPT % OS.get_process_id()])
	if pipe.is_empty():
		return
	_lock.lock()
	_helper = pipe["pid"]
	var wanted := _running
	_lock.unlock()
	if not wanted:
		OS.kill(pipe["pid"])
		return
	var lines: FileAccess = pipe["stdio"]
	while _alive():
		var line := lines.get_line()
		if line.begins_with("M "):
			_take(parse_windows(line))
		elif lines.get_error() != OK or not OS.is_process_running(pipe["pid"]):
			return
		else:
			OS.delay_msec(50)


## A /proc szövegéből: "ram" MB-ban, "times": szál → ezredmásodperc.
static func parse_proc(text: String) -> Dictionary:
	var times := {}
	var ram := 0.0
	for line in text.split("\n", false):
		if line.begins_with("VmRSS"):
			ram = line.get_slice(":", 1).strip_edges().to_float() / 1024.0
			continue
		# A szál nevében szóköz és zárójel is lehet, ezért az utolsó zárójel után számol.
		var close := line.rfind(")")
		var fields := line.substr(close + 1).split(" ", false)
		if close > 0 and fields.size() > 12:
			# Az idő századmásodpercben áll.
			times[line.to_int() if not line.contains("(") else line.get_slice("(", 0).to_int()] = (fields[11].to_int() + fields[12].to_int()) * 10
	return {"ram": ram, "times": times}


static func parse_windows(line: String) -> Dictionary:
	var parts := line.strip_edges().split(" ", false)
	var times := {}
	for i in range(2, parts.size()):
		times[parts[i].get_slice(":", 0).to_int()] = parts[i].get_slice(":", 1).to_int()
	return {"ram": parts[1].to_float() / 1024.0, "times": times}


func _take(sample: Dictionary) -> void:
	var times: Dictionary = sample["times"]
	var now := Time.get_ticks_msec()
	if times.is_empty():
		return
	if not _before.is_empty() and now > _before_tick:
		var loads: Array[float] = []
		var total := 0.0
		for id: int in times:
			var load_ := 100.0 * maxf(times[id] - _before.get(id, times[id]), 0.0) / (now - _before_tick)
			total += load_
			if load_ >= BUSY:
				loads.append(minf(load_, 100.0))
		loads.sort()
		loads.reverse()
		_lock.lock()
		_result = {"cpu": total, "threads": loads, "count": times.size(), "ram": sample["ram"]}
		_lock.unlock()
	_before = times
	_before_tick = now
