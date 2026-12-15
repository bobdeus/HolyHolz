extends Node

signal changed
signal downloaded

const REPO := "https://github.com/bobdeus/HolyHolz"
const LATEST := "https://api.github.com/repos/bobdeus/HolyHolz/releases/latest"
const APK := "user://HolyHolz-update.apk"
const PART := APK+".part"
const CHECK_INTERVAL := 6*60*60*1000

enum State { IDLE, CHECKING, CURRENT, OFFER, DOWNLOADING, READY, ERROR }
var state := State.IDLE
var message := ""
var version := ""
var asset_url := ""
var digest := ""
var expected_size := 0
var last_check := -CHECK_INTERVAL
var metadata := HTTPRequest.new()
var transfer := HTTPRequest.new()

func _ready() -> void:
	metadata.timeout = 15
	metadata.body_size_limit = 1024*1024
	transfer.timeout = 300
	transfer.use_threads = true
	add_child(metadata)
	add_child(transfer)
	metadata.request_completed.connect(on_metadata)
	transfer.request_completed.connect(on_transfer)
	remove_file(PART)
	check()

func set_state(next: State, detail: String) -> void:
	state = next
	message = detail
	changed.emit()

func remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func check(force := false) -> void:
	if state in [State.CHECKING,State.DOWNLOADING]: return
	if not force and Time.get_ticks_msec()-last_check<CHECK_INTERVAL: return
	last_check = Time.get_ticks_msec()
	set_state(State.CHECKING,"Checking for updates…")
	if metadata.request(LATEST,["Accept: application/vnd.github+json","User-Agent: HolyHolz-Android"])!=OK:
		set_state(State.ERROR,"Couldn’t reach GitHub. Try again when you’re online.")

func version_code(value: String) -> int:
	var parts := value.split(".")
	if parts.size()!=3: return -1
	for part in parts:
		if not part.is_valid_int() or str(part.to_int())!=part or part.to_int()<0: return -1
	if parts[0].length()>6 or parts[1].to_int()>99 or parts[2].to_int()>99: return -1
	return parts[0].to_int()*10000+parts[1].to_int()*100+parts[2].to_int()

func on_metadata(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200:
		set_state(State.ERROR,"Couldn’t check for updates. Try again later.")
		return
	var release: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not release is Dictionary or release.get("draft",true) or release.get("prerelease",true):
		set_state(State.ERROR,"Couldn’t read the latest stable release.")
		return
	var tag := str(release.get("tag_name",""))
	version = tag.trim_prefix("v")
	if not tag.begins_with("v") or version_code(version)<1:
		set_state(State.ERROR,"Couldn’t read the release version.")
		return
	if version_code(version)<=version_code(ProjectSettings.get_setting("application/config/version")):
		remove_file(APK)
		set_state(State.CURRENT,"You have the latest version.")
		return
	var name_expected := "HolyHolz-%s.apk" % version
	asset_url = "%s/releases/download/%s/%s" % [REPO,tag,name_expected]
	for asset in release.get("assets",[]):
		if asset.get("browser_download_url","")!=asset_url or asset.get("state","")!="uploaded": continue
		var checksum := str(asset.get("digest",""))
		digest = checksum.trim_prefix("sha256:")
		expected_size = int(asset.get("size",0))
		if not checksum.begins_with("sha256:") or digest.length()!=64 or not digest.is_valid_hex_number(false) or expected_size<=0: continue
		if verified(APK):
			set_state(State.READY,"Version %s is ready to install." % version)
		else:
			set_state(State.OFFER,"Version %s is available (%d MB)." % [version,ceili(expected_size/1000000.0)])
		return
	set_state(State.ERROR,"The new APK is still being published. Check back shortly.")

func verified(path: String) -> bool:
	if not FileAccess.file_exists(path): return false
	var file := FileAccess.open(path,FileAccess.READ)
	return file!=null and file.get_length()==expected_size and FileAccess.get_sha256(path)==digest

func download() -> void:
	if state!=State.OFFER: return
	transfer.download_file = PART
	transfer.body_size_limit = expected_size
	set_state(State.DOWNLOADING,"Downloading HolyHolz %s…" % version)
	if transfer.request(asset_url,["User-Agent: HolyHolz-Android"])!=OK:
		set_state(State.OFFER,"Download couldn’t start. Tap to retry.")

func on_transfer(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200 or not verified(PART):
		remove_file(PART)
		set_state(State.OFFER,"Download incomplete or invalid. Tap to retry.")
		return
	remove_file(APK)
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(PART),ProjectSettings.globalize_path(APK))!=OK:
		set_state(State.OFFER,"Couldn’t save the update. Check your free space and retry.")
		return
	set_state(State.READY,"Version %s is ready to install." % version)
	downloaded.emit()

func install() -> void:
	if state!=State.READY: return
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var intents = JavaClassWrapper.wrap("android.content.Intent")
	var intent = intents.Intent()
	var uri = JavaClassWrapper.wrap("android.net.Uri")
	if JavaClassWrapper.wrap("android.os.Build$VERSION").SDK_INT>=26 and not activity.getPackageManager().canRequestPackageInstalls():
		intent.setAction("android.settings.MANAGE_UNKNOWN_APP_SOURCES")
		intent.setData(uri.parse("package:"+activity.getPackageName()))
		set_state(State.READY,"Allow HolyHolz to install apps, then return and tap Install update.")
	else:
		var files = JavaClassWrapper.wrap("java.io.File")
		var provider = JavaClassWrapper.wrap("androidx.core.content.FileProvider")
		var apk_uri = provider.getUriForFile(activity,activity.getPackageName()+".fileprovider",files.File(ProjectSettings.globalize_path(APK)))
		intent.setAction("android.intent.action.VIEW")
		intent.setDataAndType(apk_uri,"application/vnd.android.package-archive")
		intent.addFlags(1) # FLAG_GRANT_READ_URI_PERMISSION
	activity.startActivity(intent)
