#NoTrayIcon
#include "include\udf.au3"

Global $WINVERSION = _WINAPI_GETVERSION ( )
Global Const $APPVERSION = "3.9.101"
Global $APPNAME = StringRegExpReplace ( @ScriptName , "\.[^.]*$" , "" )
Global $INIFILE = @ScriptDir & "\" & $APPNAME & ".ini"
; The interface is English only. The Language key is still written so an older ini
; does not look corrupt, but it no longer selects anything.
; Declared once at file scope. A Local inside a branch or loop is what raised
; "Variable used without being declared" at runtime, three releases running.
Global $IEXTRACT = 0 , $ALOGH = - 1 , $SENTRIES = "" , $SENTRY = "" , $SATTRIB = "" , $SDET = ""
Global $ZD = "" , $ZCO = "" , $COMPANY = "" , $DESCRIPTION = "" , $CFTDIR = ""
Global $SUNPACKED = "" , $FILE = "" , $SEARCH = - 1

Global $CHROMEISRUNNING = 0
; Shared by the install and download path. They used to be created on first
; assignment, so a read before that point raised "Variable used without being
; declared" - the error in every crash report.
Global $ARESULTS = "" , $ASENDDATEPART = "" , $ASENDTIMEPART = "" , $ASSTARTTIMEPART = ""
Global $ASTIMEPART = "" , $BINARYDATA = "" , $BRAVEFILEVERSION = "" , $BROWSERTYPE1 = ""
Global $CHROMEPLUSPLUSDLL = "" , $CHROMEPLUSPLUSINI = "" , $CMD = "" , $EXE = ""
Global $FILEHANDLE = - 1 , $FIREFOXFILEVERSION = "" , $FUGAI = "" , $FUGAI2 = ""
Global $GREENCHROMEDLL = "" , $GREENCHROMEINI = "" , $ISBRAVEZIP = 0 , $LANGAPPLYUPDATE = ""
Global $LANGCHROMENOTEXISTSTIPS = "" , $LANGEXTRACTINGCHROME = "" , $LANGSETTINGSTIPS = ""
Global $LANGUPDATECLOSECHROME = "" , $LANGUPDATEDTO = "" , $LIST = "" , $MSG = ""
Global $OBJITEM = 0 , $PACADDRESS = "" , $PAGE = "" , $PID = 0 , $PORT = ""
Global $POS = 0 , $PROG = "" , $RESPONSETIMER = "" , $SETATEXT = "" , $SETDLL = ""
Global $SPROXY = "" , $TEMPDIR = "" , $TIPS = "" , $VAR = "" , $VIVALDIFILEVERSION = ""

Global $PORTABLELIST [ 3 ] = [ "Profile" , "Data" , "Temp" ]
Global $PORTABLEI = 0 , $PORTABLENAME = ""
; Read in a branch before any assignment would have created them, which raises
; "Variable used without being declared". $ISBRAVEZIP was exactly that bug and is
; declared with the other shared install names above.
Global $EDGEVERSION = "" , $HWND_BROWSER = 0
Global $MOUSE2SWITCHTAB3 = 0 , $MOUSECLICK2CLOSETAB3 = 0 , $RIGHTCLICK2CLOSETAB3 = 0

Global $LANGUAGE = "en-US"
Global $LANGFILE = LANGCHECK ( )
Global $PROXYTYPE , $PROXYSEVER , $PROXYPORT
Global $USERAGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36"
Global $__HWND_VARS
If $CMDLINE [ 0 ] > 0 And $CMDLINE [ 1 ] = "child_thread_by" Then
	$__HWND_VARS = HWnd ( $CMDLINE [ 2 ] )
	Local $I , $P = ""
	For $I = 4 To $CMDLINE [ 0 ]
		$P &= """" & $CMDLINE [ $I ] & ""","
	Next
	$P = StringTrimRight ( $P , 1 )
	Execute ( $CMDLINE [ 3 ] & "(" & $P & ")" )
	Exit
EndIf
; Per-monitor scaling: without this the whole UI is blurry at 125% and above.
DllCall ( "user32.dll" , "bool" , "SetProcessDPIAware" )
$__HWND_VARS = GUICreate ( "main thread" )
GUICtrlCreateEdit ( "" , 0 , 0 , 350 )
If _HASPARAM ( "/selftest" ) Then
	Exit _SELFTEST ( )
EndIf
; B10: two instances would fight over the ini and the update lock.
Local $IOTHERINSTANCE = APPISRUNNING ( @ScriptFullPath )
If $IOTHERINSTANCE And $IOTHERINSTANCE <> @AutoItPID Then
	_LOG ( "second instance refused, already running as pid " & $IOTHERINSTANCE )
	Exit
EndIf
; B5: an interrupted update can leave several hundred MB in ~update and ~updated.
Local $SCHROMEPATH = IniRead ( $INIFILE , "Settings" , "ChromePath" , "" )
If $SCHROMEPATH <> "" Then
	Local $SCHROMEDIR = StringRegExpReplace ( FULLPATH ( $SCHROMEPATH ) , "\\[^\\]*$" , "" )
	If $SCHROMEDIR <> "" And FileExists ( $SCHROMEDIR ) Then
		If FileExists ( $SCHROMEDIR & "\~updated" ) Then DirRemove ( $SCHROMEDIR & "\~updated" , 1 )
		If FileExists ( $SCHROMEDIR & "\~update" ) Then DirRemove ( $SCHROMEDIR & "\~update" , 1 )
	EndIf
EndIf
Func _STARTTHREAD ( $EXE , $FUNCTION , $P1 = "" , $P2 = "" , $P3 = "" , $P4 = "" , $P5 = "" , $P6 = "" , $P7 = "" , $P8 = "" , $P9 = "" , $P10 = "" )
	Local $I , $P , $PARA
	For $I = 1 To 10
		$P = Eval ( "p" & $I )
		If StringInStr ( $P , " " ) Then
			$P = """" & $P & """"
		EndIf
		$PARA &= " " & $P
	Next
	$PARA = StringStripWS ( $PARA , 3 )
	If $EXE == @ScriptFullPath Or $EXE == @ScriptName Then
		If @Compiled Then
			Return Run ( """" & @AutoItExe & """ child_thread_by " & $__HWND_VARS & " " & $FUNCTION & " " & $PARA )
		Else
			Return Run ( """" & @AutoItExe & """ """ & @ScriptFullPath & """ child_thread_by " & $__HWND_VARS & " " & $FUNCTION & " " & $PARA )
		EndIf
	ElseIf FileExists ( $EXE ) Then
		Return ShellExecute ( $EXE , " child_thread_by " & $__HWND_VARS & " " & $FUNCTION & " " & $PARA , "" , "open" , @SW_HIDE )
	EndIf
EndFunc
Func _KILLTHREAD ( $THREAD )
	If $THREAD And ProcessExists ( $THREAD ) Then
		Run ( @ComSpec & " /c taskkill /PID " & $THREAD & " /T /F" , "" , @SW_HIDE )
		Return SetError ( Not ProcessExists ( $THREAD ) )
	EndIf
EndFunc
Func _SETVAR ( $VAR , $IT = "" )
	Local $TEXT = ControlGetText ( $__HWND_VARS , "" , "Edit1" )
	$TEXT = StringRegExpReplace ( $TEXT , "(?i)(?m)^" & $VAR & "=.*$" , $VAR & "=" & $IT )
	If Not @extended Then
		$TEXT &= @CRLF & $VAR & "=" & $IT
	EndIf
	ControlSetText ( $__HWND_VARS , "" , "Edit1" , $TEXT )
EndFunc
Func _GETVAR ( $VAR )
	Local $TEXT = ControlGetText ( $__HWND_VARS , "" , "Edit1" )
	Local $MATCH = StringRegExp ( $TEXT , "(?i)(?m)^" & $VAR & "=(.*)$" , 1 )
	If Not @error Then
		Return SetError ( 0 , 0 , $MATCH [ 0 ] )
	Else
		Return SetError ( 1 , 0 , "" )
	EndIf
EndFunc
Global Const $ROLE_SYSTEM_PAGETAB = 37
Global Const $ROLE_SYSTEM_STATICTEXT = 41
Global Const $ROLE_SYSTEM_PUSHBUTTON = 43
Global Const $ROLE_SYSTEM_PAGETABLIST = 60
Global Const $SIID_IACCESSIBLE = "{618736E0-3C3D-11CF-810C-00AA00389B71}"
Global Const $DTAGIACCESSIBLE = "QueryInterface;" & "AddRef;" & "Release;" & "GetTypeInfoCount hresult(uint*);" & "GetTypeInfo hresult(uint;int;ptr*);" & "GetIDsOfNames hresult(struct*;wstr;uint;int;int);" & "Invoke hresult(int;struct*;int;word;ptr*;ptr*;ptr*;uint*);" & "get_accParent hresult(ptr*);" & "get_accChildCount hresult(long*);" & "get_accChild hresult(variant;idispatch*);" & "get_accName hresult(variant;bstr*);" & "get_accValue hresult(variant;bstr*);" & "get_accDescription hresult(variant;bstr*);" & "get_accRole hresult(variant;variant*);" & "get_accState hresult(variant;variant*);" & "get_accHelp hresult(variant;bstr*);" & "get_accHelpTopic hresult(bstr*;variant;long*);" & "get_accKeyboardShortcut hresult(variant;bstr*);" & "get_accFocus hresult(struct*);" & "get_accSelection hresult(variant*);" & "get_accDefaultAction hresult(variant;bstr*);" & "accSelect hresult(long;variant);" & "accLocation hresult(long*;long*;long*;long*;variant);" & "accNavigate hresult(long;variant;variant*);" & "accHitTest hresult(long;long;variant*);" & "accDoDefaultAction hresult(variant);" & "put_accName hresult(variant;bstr);" & "put_accValue hresult(variant;bstr);"
If @AutoItX64 Then
	Global $TAGVARIANT = "dword[6];"
Else
	Global $TAGVARIANT = "dword[4];"
EndIf
Global $HDLLOLEACC
Func ACCESSIBLEINI ( )
	$HDLLOLEACC = DllOpen ( "oleacc.dll" )
	DllCall ( $HDLLOLEACC , "long" , "CoInitializeEx" , "ptr" , 0 , "dword" , 2 )
	OnAutoItExitRegister ( "AccessibleExit" )
EndFunc
Func ACCESSIBLEEXIT ( )
	DllClose ( $HDLLOLEACC )
EndFunc
Func ACCESSIBLEPARENT ( $OACC , $IROLE , $ILEVEL )
	Local $I   ; loop counter
	If Not IsObj ( $OACC ) Then Return
	Local $PACC , $SNAME , $ROLE
	For $I = 1 To $ILEVEL
		$OACC .get_accParent ( $PACC )
		$OACC = ObjCreateInterface ( $PACC , $SIID_IACCESSIBLE , $DTAGIACCESSIBLE )
		If Not IsObj ( $OACC ) Then Return
		$OACC .AddRef ( )
		$OACC .get_accRole ( 0 , $ROLE )
		If $ROLE = $IROLE Then
			Dim $OP = [ $PACC , $OACC ]
			Return $OP
		EndIf
	Next
EndFunc
Func ACCESSIBLEOBJECTFROMPOINT ( $X , $Y , ByRef $PACCESSIBLE , ByRef $TVARCHILD )
	Local $TPOINT = DllStructCreate ( "long;long" )
	DllStructSetData ( $TPOINT , 1 , $X )
	DllStructSetData ( $TPOINT , 2 , $Y )
	Local $TPOINT64 = DllStructCreate ( "int64" , DllStructGetPtr ( $TPOINT ) )
	Local $TVARIANT = DllStructCreate ( $TAGVARIANT )
	Local $ARET = DllCall ( $HDLLOLEACC , "int" , "AccessibleObjectFromPoint" , "int64" , DllStructGetData ( $TPOINT64 , 1 ) , "ptr*" , 0 , "struct*" , $TVARIANT )
	If @error Or $ARET [ 0 ] Then Return SetError ( 1 )
	$PACCESSIBLE = $ARET [ 2 ]
	$TVARCHILD = $ARET [ 3 ]
	Return 1
EndFunc
Opt ( "TrayAutoPause" , 0 )
Opt ( "TrayMenuMode" , 3 )
Opt ( "TrayOnEventMode" , 1 )
Opt ( "GUIOnEventMode" , 1 )
Opt ( "WinTitleMatchMode" , 4 )
Global $FIRSTRUN = 0 , $CHROMEPATH , $CHROMEDIR , $CHROMEEXE , $USERDATADIR , $PARAMS
Global $CACHEDIR , $CACHESIZE , $PORTABLEPARAM
Global $CHROMESOURCE , $GET_LATEST_CHROME_VER = "get_latest_chrome_ver" , $SLOOKUPERR = "" , $SLOOKUPPROXY = ""
Global $LASTCHECKUPDATE , $UPDATEINTERVAL , $CHANNEL , $ISUPDATING = 0 , $X86 = 0
Global $APPUPDATE , $APPUPDATELASTCHECK , $CLIMODE = 0
Global $RUNINBACKGROUND , $EXAPP , $EXAPPAUTOEXIT , $EXAPP2 , $APPPID_BROWSER , $EXAPPPID
Global $TASKBARDIR = @AppDataDir & "\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar"
Global $TASKBARLASTCHANGE
Global $AEXAPP , $AEXAPP2 , $AEXAPPPID [ 2 ]
Global $DICKEYS , $BOSSKEY , $BOSSKEYM , $HIDE2TRAY
Global $KEEPLASTTAB
Global $MOUSECLICK2CLOSETAB
Global $MOUSE2SWITCHTAB
Global $CANCELAPPUPDATE
Global $HSETTINGS , $SETTINGSOK
Global $HSETTINGSOK , $HSETTINGSAPPLY , $HSTAUSBAR
Global $HCHROMEPATH , $HGETCHROMEPATH , $HCHROMESOURCE , $HCHECKUPDATE
Global $HCHANNEL , $HX86 , $HUPDATEINTERVAL , $HLATESTCHROMEVER , $HCURRENTVER , $HUSERDATADIR , $HCOPYDATA , $HURLLIST
Global $HAPPUPDATE , $HCACHEDIR , $HSELECTCACHEDIR , $HCACHESIZE
Global $HPARAMS , $HDOWNLOADTHREADS , $HPROXYTYPE , $HPROXYSEVER , $HPROXYPORT
Global $HRUNINBACKGROUND , $HLANGUAGE , $HEXAPP , $HEXAPPAUTOEXIT , $HEXAPP2
Global $HBOSSKEY , $HBOSSKEYM , $HBOSSKEYM1 , $HBOSSKEYM2 , $HWNDPROC , $HHIDE2TRAY
Global $HKEEPLASTTAB , $HDOUBLECLICK2CLOSETAB , $HRIGHTCLICK2CLOSETAB , $HMOUSE2SWITCHTAB
Global $CHROMEFILEVERSION , $LATESTCHROMEVER , $LATESTCHROMEURLS , $SELECTEDURL
Global $DEFAULTCHROMEDIR , $DEFAULTCHROMEVER , $DEFAULTUSERDATADIR
Global $TRAYTIPPROGRESS = 0
Global $ITHREADPID , $DOWNLOADTHREADS
Global $MOUSECLICK2CLOSETAB2 , $RIGHTCLICK2CLOSETAB2 , $MOUSE2SWITCHTAB2 , $AMOUSEINC , $BMOUSEINC , $GREENCHROME , $HGREENCHROME , $SETGC , $GCSETTING , $CHROMEPLUSPLUS , $HCHROMEPLUSPLUS , $SETCPP , $CPPSETTINGTIPS , $TABPLUS , $HTABPLUS , $HOOKBOX , $HHOOKBOX , $MOUSEINCA , $MOUSEINCB , $NOTFOUND , $PLEASECHECK , $AND , $WUXIAOAPP , $INJECTGC1 , $INJECTCPP1 , $INJECTEPP1 , $INJECTGC2 , $INJECTCPP2 , $INJECTEPP2 , $INJECTGC3 , $INJECTCPP3 , $INJECTEPP3 , $REMOVEGC1 , $REMOVECPP1 , $REMOVEEPP1 , $REMOVEGC2 , $REMOVECPP2 , $REMOVEEPP2 , $REMOVEGC3 , $REMOVECPP3 , $REMOVEEPP3 , $PLEASEDOWNLOAD , $ABOUT2 , $HURLCOPY , $HURLDOWNLOAD , $ISCHROME , $ISCHROMIUM , $ISEDGE , $ISVIVALDI , $ISBRAVE , $ISFIREFOX , $ISCENT , $ISCENTPRO , $PLATFORM , $HPLATFORM , $BROWSERTYPE , $HBROWSERTYPE , $VERSION1 , $EDGEFILEVERSION , $LANGCHROMESOURCESYS , $LANGCHROMESOURCEINSTALLER , $GUANFANG , $CPPAUTOSET , $EPPAUTOSET , $GCAUTOSET , $GREENCHROMEAUTO , $CHROMEPLUSPLUSAUTO , $BROWSERBIT , $HPROGRESS1 , $LATEST , $FIRSTUPDATECHECK
Global $CACHESIZESMART , $CHECKDEFAULTBROWSER
Global $DEFAULTPROFDIR , $HPROFILEDIR
Global $HCOPYPROFILE , $HPLUGINSDIR , $PLUGINSDIR , $HGETPLUGINSDIR
Global $HGETCACHEDIR , $HCACHESIZESMART
Global $AEXAPP , $AEXAPP2 , $AEXAPPPID [ 2 ]
Global $HEVENT , $CLIENTKEY , $FILEASSO , $URLASSO
Const $AU3_LCLICK = 1024 + 6658
Const $AU3_LDCLICK = 1024 + 6660
Const $AU3_LDROP = 1024 + 6662
Const $AU3_RCLICK = 1024 + 6914
Const $AU3_RDCLICK = 1024 + 6916
Const $AU3_RDROP = 1024 + 6918
Const $AU3_MCLICK = 1024 + 7170
Const $AU3_MDCLICK = 1024 + 7172
Const $AU3_MDROP = 1024 + 7174
Const $AU3_XCLICK = 1024 + 7426
Const $AU3_XDCLICK = 1024 + 7428
Const $AU3_XDROP = 1024 + 7430
Const $AU3_WHEELUP = 1024 + 7938
Const $AU3_WHEELDOWN = 1024 + 7940
Global $CHROMEISHIDDEN
Global $HHOOKDLL , $HHOOKLIB , $HMOUSEHOOK
Global $HEVENT_REG , $CLIENTKEY , $PROGID
Global $AREG [ 7 ] [ 3 ] = [ [ $HKEY_CURRENT_USER , "Software\Clients\StartMenuInternet" ] , [ $HKEY_LOCAL_MACHINE , "Software\Clients\StartMenuInternet" ] , [ $HKEY_CLASSES_ROOT , "ftp" ] , [ $HKEY_CLASSES_ROOT , "http" ] , [ $HKEY_CLASSES_ROOT , "https" ] , [ $HKEY_CLASSES_ROOT , "" ] , [ $HKEY_CLASSES_ROOT , "" ] ]
If Not @AutoItX64 Then
	$HKLM_SOFTWARE_32 = "HKLM\SOFTWARE"
	$HKLM_SOFTWARE_64 = "HKLM64\SOFTWARE"
Else
	$HKLM_SOFTWARE_32 = "HKLM\SOFTWARE\Wow6432Node"
	$HKLM_SOFTWARE_64 = "HKLM64\SOFTWARE"
EndIf
Global $AFILEASSO [ 6 ] = [ ".htm" , ".html" , ".shtml" , ".webp" , ".xht" , ".xhtml" ]
Global $AURLASSO [ 13 ] = [ "ftp" , "http" , "https" , "irc" , "mailto" , "mms" , "news" , "nntp" , "sms" , "smsto" , "tel" , "urn" , "webcal" ]
FileChangeDir ( @ScriptDir )
Global $ENVID = RegRead ( "HKLM64\SOFTWARE\Microsoft\Cryptography" , "MachineGuid" )
$ENVID &= RegRead ( "HKLM64\SOFTWARE\Microsoft\Windows NT\CurrentVersion" , "InstallDate" )
$ENVID &= DriveGetSerial ( @HomeDrive & "\" )
$ENVID = StringTrimLeft ( _WINAPI_HASHSTRING ( $ENVID , 0 , 16 ) , 2 )
$NOTFOUND = StringFormat ( LANG ( "GUI" , "NotFound" , "Not found" ) )
$PLEASECHECK = StringFormat ( LANG ( "GUI" , "PleaseCheck" , ", please check the configuration" ) )
$AND = StringFormat ( LANG ( "GUI" , "And" , "and" ) )
$WUXIAOAPP = StringFormat ( LANG ( "GUI" , "wuxiaoapp" , "Not a valid 32-bit or 64-bit Windows application" ) )
$INJECTGC1 = StringFormat ( LANG ( "GUI" , "injectgc1" , "Inject GreenChrome successfully, restart the browser to take effect!" ) )
$INJECTGC2 = StringFormat ( LANG ( "GUI" , "injectgc2" , "Inject GreenChrome successfully!" ) )
$INJECTGC3 = StringFormat ( LANG ( "GUI" , "injectgc3" , "Inject GreenChrome failed!" ) )
$REMOVEGC1 = StringFormat ( LANG ( "GUI" , "removegc1" , "Remove GreenChrome successfully, restart the browser to take effect!" ) )
$REMOVEGC2 = StringFormat ( LANG ( "GUI" , "removegc2" , "Remove GreenChrome successfully" ) )
$REMOVEGC3 = StringFormat ( LANG ( "GUI" , "removegc3" , "Remove GreenChrome failed!" ) )
$PLEASEDOWNLOAD = StringFormat ( LANG ( "GUI" , "PleaseDownload" , ",please download the program file first! \nDownload now? \n\n [Yes]: Press the settings in the [General] tab to download immediately [No]: Do not download" ) )
$GUANFANG = StringFormat ( LANG ( "GUI" , "guanfang" , "Official" ) )
$CHROMESOURCE = $GUANFANG
If Not FileExists ( $INIFILE ) Then
	$FIRSTRUN = 1
	IniWrite ( $INIFILE , "Settings" , "AppVersion" , $APPVERSION )
	IniWrite ( $INIFILE , "Settings" , "Language" , "en-US" )
	IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\chrome.exe" )
	IniWrite ( $INIFILE , "Settings" , "UserDataDir" , ".\Data" )
	IniWrite ( $INIFILE , "Settings" , "PluginsDir" , "" )
	IniWrite ( $INIFILE , "Settings" , "CacheDir" , "" )
	IniWrite ( $INIFILE , "Settings" , "CacheSize" , 0 )
	IniWrite ( $INIFILE , "Settings" , "CacheSizeSmart" , 0 )
	IniWrite ( $INIFILE , "Settings" , "Platform" , "win" )
	IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Chrome" )
	IniWrite ( $INIFILE , "Settings" , "Channel" , "Stable" )
	IniWrite ( $INIFILE , "Settings" , "x86" , 1 )
	IniWrite ( $INIFILE , "Settings" , "ChromeSource" , $GUANFANG )
	IniWrite ( $INIFILE , "Settings" , "LastCheckUpdate" , "2016/05/01 00:00:00" )
	IniWrite ( $INIFILE , "Settings" , "UpdateInterval" , 0 )
	IniWrite ( $INIFILE , "Settings" , "ProxyType" , "DIRECT" )
	IniWrite ( $INIFILE , "Settings" , "UpdateProxy" , "" )
	IniWrite ( $INIFILE , "Settings" , "UpdatePort" , "" )
	IniWrite ( $INIFILE , "Settings" , "DownloadThreads" , 3 )
	IniWrite ( $INIFILE , "Settings" , "Params" , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
	IniWrite ( $INIFILE , "Settings" , "RunInBackground" , 1 )
	IniWrite ( $INIFILE , "Settings" , "FirstUpdateCheck" , 1 )
	IniWrite ( $INIFILE , "Settings" , "AppUpdate" , 1 )
	IniWrite ( $INIFILE , "Settings" , "AppUpdateLastCheck" , "2016/05/01 00:00:00" )
	IniWrite ( $INIFILE , "Settings" , "CheckDefaultBrowser" , 1 )
	IniWrite ( $INIFILE , "Settings" , "ExApp" , "" )
	IniWrite ( $INIFILE , "Settings" , "ExAppAutoExit" , 1 )
	IniWrite ( $INIFILE , "Settings" , "ExApp2" , "" )
	IniWrite ( $INIFILE , "Settings" , "Bosskey" , "^`" )
	IniWrite ( $INIFILE , "Settings" , "BosskeyM" , $AU3_RDCLICK )
	IniWrite ( $INIFILE , "Settings" , "Hide2Tray" , 1 )
	IniWrite ( $INIFILE , "Settings" , "MouseClick2CloseTab" , 7684 & "|" & 7938 )
	IniWrite ( $INIFILE , "Settings" , "Mouse2SwitchTab" , 8964 & "|" & 8962 )
	IniWrite ( $INIFILE , "Settings" , "KeepLastTab" , 0 )
	IniWrite ( $INIFILE , "Settings" , "MouseIncA" , 0 )
	IniWrite ( $INIFILE , "Settings" , "MouseIncB" , 0 )
	IniWrite ( $INIFILE , "Settings" , "HookBox" , 0 )
	IniWrite ( $INIFILE , "Settings" , "TabPlus" , 1 )
	IniWrite ( $INIFILE , "Settings" , "GreenChrome" , 0 )
	IniWrite ( $INIFILE , "Settings" , "GreenChromeAuto" , 1 )
	IniWrite ( $INIFILE , "Settings" , "LastChromePath" , "" )
	IniWrite ( $INIFILE , "Settings" , "LastUserDataDir" , "" )
EndIf
; Portable: profile, data and temp live beside the exe, so the app leaves nothing
; on the machine it runs on.
For $PORTABLEI = 0 To 2
	$PORTABLENAME = $PORTABLELIST [ $PORTABLEI ]
	If Not FileExists ( @ScriptDir & "\" & $PORTABLENAME ) Then DirCreate ( @ScriptDir & "\" & $PORTABLENAME )
Next

$CHROMEPATH = IniRead ( $INIFILE , "Settings" , "ChromePath" , "" )
$USERDATADIR = IniRead ( $INIFILE , "Settings" , "UserDataDir" , "" )
; E8: named profiles. ActiveProfile wins over UserDataDir, so one installation can keep
; several browsers or several people apart under App\Profiles\<name>.
Local $SACTIVEPROFILE = IniRead ( $INIFILE , "Settings" , "ActiveProfile" , "" )
; E8: /profile <name> picks a profile for this run and remembers it, so a shortcut
; can carry its own data folder without a settings dialog.
For $I = 1 To $CMDLINE [ 0 ] - 1
	If $CMDLINE [ $I ] = "/profile" And $CMDLINE [ $I + 1 ] <> "" Then
		$SACTIVEPROFILE = $CMDLINE [ $I + 1 ]
		IniWrite ( $INIFILE , "Settings" , "ActiveProfile" , $SACTIVEPROFILE )
		_LOG ( "/profile " & $SACTIVEPROFILE )
	EndIf
Next
If $SACTIVEPROFILE <> "" Then
	; A profile name becomes a folder name: refuse anything that could climb out of
	; App\Profiles, or that Windows cannot use as a folder.
	If StringRegExp ( $SACTIVEPROFILE , '[\\/:*?"<>|]' ) Or StringInStr ( $SACTIVEPROFILE , ".." ) Then
		_LOG ( "profile name rejected: " & $SACTIVEPROFILE )
		$SACTIVEPROFILE = ""
	Else
		$USERDATADIR = @ScriptDir & "\Profile\" & $SACTIVEPROFILE
		If Not FileExists ( $USERDATADIR ) Then DirCreate ( $USERDATADIR )
	EndIf
EndIf
$PLUGINSDIR = IniRead ( $INIFILE , "Settings" , "PluginsDir" , "" )
$CACHEDIR = IniRead ( $INIFILE , "Settings" , "CacheDir" , "" )
$CACHESIZE = IniRead ( $INIFILE , "Settings" , "CacheSize" , "" )
$CACHESIZESMART = IniRead ( $INIFILE , "Settings" , "CacheSizeSmart" , "" )
$PLATFORM = IniRead ( $INIFILE , "Settings" , "Platform" , "" )
$BROWSERTYPE = IniRead ( $INIFILE , "Settings" , "BrowserType" , "" )
$CHANNEL = IniRead ( $INIFILE , "Settings" , "Channel" , "" )
$X86 = IniRead ( $INIFILE , "Settings" , "x86" , "" )
$CHROMESOURCE = IniRead ( $INIFILE , "Settings" , "ChromeSource" , "" )
$GET_LATEST_CHROME_VER = "get_latest_chrome_ver"
$LASTCHECKUPDATE = IniRead ( $INIFILE , "Settings" , "LastCheckUpdate" , "" )
$UPDATEINTERVAL = IniRead ( $INIFILE , "Settings" , "UpdateInterval" , "" )
$PROXYTYPE = IniRead ( $INIFILE , "Settings" , "ProxyType" , "" )
$PROXYSEVER = IniRead ( $INIFILE , "Settings" , "UpdateProxy" , "" )
$PROXYPORT = IniRead ( $INIFILE , "Settings" , "UpdatePort" , "" )
$DOWNLOADTHREADS = IniRead ( $INIFILE , "Settings" , "DownloadThreads" , "" )
; D3: the segmented downloader is happiest between one and four connections. The ini
; can hold anything, including an empty string from a hand-edited file.
$DOWNLOADTHREADS = Int ( $DOWNLOADTHREADS )
If $DOWNLOADTHREADS < 1 Then $DOWNLOADTHREADS = 1
If $DOWNLOADTHREADS > 4 Then $DOWNLOADTHREADS = 4
$PARAMS = IniRead ( $INIFILE , "Settings" , "Params" , "" )
$RUNINBACKGROUND = IniRead ( $INIFILE , "Settings" , "RunInBackground" , "" )
$FIRSTUPDATECHECK = IniRead ( $INIFILE , "Settings" , "FirstUpdateCheck" , "" )
$APPUPDATE = IniRead ( $INIFILE , "Settings" , "AppUpdate" , "" )
$APPUPDATELASTCHECK = IniRead ( $INIFILE , "Settings" , "AppUpdateLastCheck" , "" )
$CHECKDEFAULTBROWSER = IniRead ( $INIFILE , "Settings" , "CheckDefaultBrowser" , "" )
$EXAPP = IniRead ( $INIFILE , "Settings" , "ExApp" , "" )
$EXAPPAUTOEXIT = IniRead ( $INIFILE , "Settings" , "ExAppAutoExit" , "" )
$EXAPP2 = IniRead ( $INIFILE , "Settings" , "ExApp2" , "" )
$BOSSKEY = IniRead ( $INIFILE , "Settings" , "Bosskey" , "" )
$BOSSKEYM = IniRead ( $INIFILE , "Settings" , "BosskeyM" , "" )
$HIDE2TRAY = IniRead ( $INIFILE , "Settings" , "Hide2Tray" , "" )
$MOUSECLICK2CLOSETAB = IniRead ( $INIFILE , "Settings" , "MouseClick2CloseTab" , "" )
$MOUSE2SWITCHTAB = IniRead ( $INIFILE , "Settings" , "Mouse2SwitchTab" , "" )
$KEEPLASTTAB = IniRead ( $INIFILE , "Settings" , "KeepLastTab" , "" )
$MOUSEINCA = IniRead ( $INIFILE , "Settings" , "MouseIncA" , "" )
$MOUSEINCB = IniRead ( $INIFILE , "Settings" , "MouseIncB" , "" )
$HOOKBOX = IniRead ( $INIFILE , "Settings" , "HookBox" , "" )
$TABPLUS = IniRead ( $INIFILE , "Settings" , "TabPlus" , "" )
$GREENCHROME = IniRead ( $INIFILE , "Settings" , "GreenChrome" , "" )
$GREENCHROMEAUTO = IniRead ( $INIFILE , "Settings" , "GreenChromeAuto" , "" )
$CHROMEPLUSPLUS = IniRead ( $INIFILE , "Settings" , "ChromePlusPlus" , "" )
$CHROMEPLUSPLUSAUTO = IniRead ( $INIFILE , "Settings" , "ChromePlusPlusAuto" , "" )
$LASTCHROMEPATH = IniRead ( $INIFILE , "Settings" , "LastChromePath" , "" )
$LASTUSERDATADIR = IniRead ( $INIFILE , "Settings" , "LastUserDataDir" , "" )
; F1: /update runs the update without a desktop and exits.
If _HASPARAM ( "/doctor" ) Then
	; After the settings are read: the checks use them.
	Exit _DOCTOR ( )
EndIf
If _HASPARAM ( "/update" ) Then $CLIMODE = 1
_LOG ( "start v" & $APPVERSION & " browser=" & IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) & " channel=" & IniRead ( $INIFILE , "Settings" , "Channel" , "" ) & " os=" & @OSVersion & " tls=" & RegRead ( "HKLM\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL\Protocols\TLS 1.2\Client" , "Enabled" ) )

If $APPVERSION <> IniRead ( $INIFILE , "Settings" , "AppVersion" , "" ) Then
	$FIRSTRUN = 1
	IniWrite ( $INIFILE , "Settings" , "AppVersion" , $APPVERSION )
EndIf
Opt ( "ExpandEnvStrings" , 1 )
EnvSet ( "APP" , @ScriptDir )
If ( $CMDLINE [ 0 ] = 1 And $CMDLINE [ 1 ] = "-set" ) Or $FIRSTRUN Or Not FileExists ( $CHROMEPATH ) Or Not FileExists ( $USERDATADIR ) Then
	If $CLIMODE Then
		_LOG ( "/update: configuration incomplete, refusing to open a dialog" )
		Exit ( 3 )
	EndIf
	CREATESETTINGSSHORTCUT ( @ScriptDir & "\" & $APPNAME & ".vbs" )
	SETTINGS ( )
EndIf
$CHROMEPATH = FULLPATH ( $CHROMEPATH )
SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
$USERDATADIR = FULLPATH ( $USERDATADIR )
If _HASPARAM ( "/rollback" ) Then
	; D4: put the previous build back and exit. Nothing else runs.
	Local $SROLLDIR = $CHROMEDIR & ".previous"
	If Not FileExists ( $SROLLDIR ) Then
		_LOG ( "/rollback: no previous build at " & $SROLLDIR )
		Exit ( 4 )
	EndIf
	Local $SBADDIR2 = $CHROMEDIR & ".bad"
	If FileExists ( $SBADDIR2 ) Then DirRemove ( $SBADDIR2 , 1 )
	If Not DirMove ( $CHROMEDIR , $SBADDIR2 , 1 ) Then
		_LOG ( "/rollback: could not move the current build aside" )
		Exit ( 5 )
	EndIf
	If DirMove ( $SROLLDIR , $CHROMEDIR , 1 ) Then
		DirRemove ( $SBADDIR2 , 1 )
		_LOG ( "/rollback: restored " & $CHROMEDIR )
		Exit ( 0 )
	EndIf
	DirMove ( $SBADDIR2 , $CHROMEDIR , 1 )
	_LOG ( "/rollback: restore failed, current build put back" )
	Exit ( 6 )
EndIf
If $CLIMODE Then
	; Nobody to click: every prompt answers itself, the outcome is the exit code.
	Local $ICLIUPDATED = UPDATECHROME ( $CHROMEPATH , $CHANNEL )
	_LOG ( "/update finished with " & $ICLIUPDATED )
	If $ICLIUPDATED = 1 Then
		Exit ( 0 )
	Else
		Exit ( 1 )
	EndIf
EndIf
If IsAdmin ( ) And $CMDLINE [ 0 ] = 1 And $CMDLINE [ 1 ] = "-SetDefaultGlobal" Then
	If StringInStr ( IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) , "Firefox" ) Then
		FIREFOXCHECKDEFAULTBROWSER ( $CHROMEPATH )
	Else
		CHECKDEFAULTBROWSER ( $CHROMEPATH )
	EndIf
	Exit
EndIf
Func CHECKSETTING ( )
	If FileExists ( $CHROMEPATH ) Then
		If _WINAPI_GETBINARYTYPE ( $CHROMEPATH ) Then
			Switch @extended
			Case $SCS_32BIT_BINARY , $SCS_64BIT_BINARY
		Case Else
				$MSG = """" & $CHROMEPATH & """" & $WUXIAOAPP & $PLEASECHECK
				MsgBox ( 64 , "MyBrowser" , $MSG )
				Return
			EndSwitch
		Else
			$MSG = """" & $CHROMEPATH & """" & $WUXIAOAPP & $PLEASECHECK
			MsgBox ( 64 , "MyBrowser" , $MSG )
			Return
		EndIf
	EndIf
EndFunc
CHECKSETTING ( )
For $I = 1 To $CMDLINE [ 0 ]
	If StringInStr ( $CMDLINE [ $I ] , " " ) Then
		$PARAMS &= " """ & $CMDLINE [ $I ] & """"
	Else
		$PARAMS &= " " & $CMDLINE [ $I ]
	EndIf
Next
If StringInStr ( IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) , "Firefox" ) Then
	If $PLUGINSDIR <> "" Then
		$PLUGINSDIR = FULLPATH ( $PLUGINSDIR )
		EnvSet ( "MOZ_PLUGIN_PATH" , $PLUGINSDIR )
	EndIf
	FileDelete ( $CHROMEDIR & "\defaults\pref\mybrowser.js" )
	FileDelete ( $CHROMEDIR & "\mybrowser.cfg" )
	$CHROMEISRUNNING = PROFILEINUSE ( $USERDATADIR )
	If Not $CHROMEISRUNNING Then
		Local $CONFIG = CHECKPREFS ( )
		If $CONFIG Then
			FileWrite ( $CHROMEDIR & "\defaults\pref\mybrowser.js" , "pref(""general.config.obscure_value"", 0);" & @CRLF & "pref(""general.config.filename"", ""mybrowser.cfg"");" & @CRLF )
			FileWrite ( $CHROMEDIR & "\mybrowser.cfg" , $CONFIG )
		EndIf
	EndIf
	If $LASTCHROMEPATH <> "" Or $LASTUSERDATADIR <> "" Then
		If $LASTCHROMEPATH <> $CHROMEPATH Or $LASTUSERDATADIR <> $USERDATADIR Then
			UPDATEADDONSTARUP ( )
			UPDATEEXTENSIONSJSON ( )
		EndIf
	EndIf
	If $MOUSEINCA = 1 Then
		MOUSEINC ( )
	Else
		If FileExists ( $CHROMEDIR & "\MouseInc.exe" ) Then FileDelete ( $CHROMEDIR & "\MouseInc.exe" )
		If FileExists ( $CHROMEDIR & "\MouseInc.Settings.zip" ) Then FileDelete ( $CHROMEDIR & "\MouseInc.Settings.zip" )
		If FileExists ( $CHROMEDIR & "\MouseInc.json" ) Then FileDelete ( $CHROMEDIR & "\MouseInc.json" )
	EndIf
	If $TABPLUS = 1 Then
		If $MOUSECLICK2CLOSETAB Or $MOUSE2SWITCHTAB Then
			TABPLUS ( )
		EndIf
	Else
		If FileExists ( $CHROMEDIR & "\TabPlus.exe" ) Then FileDelete ( $CHROMEDIR & "\TabPlus.exe" )
		If FileExists ( $CHROMEDIR & "\TabPlus.ini" ) Then FileDelete ( $CHROMEDIR & "\TabPlus.ini" )
	EndIf
	$APPPID_BROWSER = Run ( """" & $CHROMEPATH & """ -profile """ & $USERDATADIR & """ " & $PARAMS , $CHROMEDIR )
	FileChangeDir ( @ScriptDir )
	CREATESETTINGSSHORTCUT ( @ScriptDir & "\" & $APPNAME & ".vbs" )
	If $CHROMEISRUNNING Then
		$EXE = StringRegExpReplace ( @AutoItExe , ".*\\" , "" )
		$LIST = ProcessList ( $EXE )
		For $I = 1 To $LIST [ 0 ] [ 0 ]
			If $LIST [ $I ] [ 1 ] <> @AutoItPID And GETPROCPATH ( $LIST [ $I ] [ 1 ] ) = @AutoItExe Then
				Exit
			EndIf
		Next
	EndIf
	If $EXAPP <> "" Then
		$AEXAPP = StringSplit ( $EXAPP , "||" , 1 )
		ReDim $AEXAPPPID [ $AEXAPP [ 0 ] + 1 ]
		$AEXAPPPID [ 0 ] = $AEXAPP [ 0 ]
		For $I = 1 To $AEXAPP [ 0 ]
			$MATCH = StringRegExp ( $AEXAPP [ $I ] , "^""(.*?)"" *(.*)" , 1 )
			If @error Then
				$FILE = $AEXAPP [ $I ]
				$ARGS = ""
			Else
				$FILE = $MATCH [ 0 ]
				$ARGS = $MATCH [ 1 ]
			EndIf
			$FILE = FULLPATH ( $FILE )
			$AEXAPPPID [ $I ] = ProcessExists ( StringRegExpReplace ( $FILE , ".*\\" , "" ) )
			If Not $AEXAPPPID [ $I ] And FileExists ( $FILE ) Then
				$AEXAPPPID [ $I ] = ShellExecute ( $FILE , $ARGS , StringRegExpReplace ( $FILE , "\\[^\\]+$" , "" ) )
			EndIf
		Next
	EndIf
	If $CHECKDEFAULTBROWSER Then
		FIREFOXCHECKDEFAULTBROWSER ( $CHROMEPATH )
	EndIf
	WinWait ( "[REGEXPCLASS:(?i)MozillaWindowClass;REGEXPTITLE:(?i)Firefox]" , "" , 15 )
	$HWND_BROWSER = GETHWNDBYPID ( $APPPID_BROWSER , "MozillaWindowClass" )
	Global $APPUSERMODELID
	If FileExists ( $TASKBARDIR ) Then
		$APPUSERMODELID = _WINDOWAPPID ( $HWND_BROWSER )
		CHECKFIREFOXPINNEDPROGRAMS ( $CHROMEPATH )
	EndIf
	If Not $RUNINBACKGROUND Then
		Exit
	EndIf
	If $CHECKDEFAULTBROWSER Then
		$HEVENT = _WINAPI_CREATEEVENT ( )
		For $I = 0 To UBound ( $AREG ) - 1
			If $AREG [ $I ] [ 1 ] Then
				$AREG [ $I ] [ 2 ] = _WINAPI_REGOPENKEY ( $AREG [ $I ] [ 0 ] , $AREG [ $I ] [ 1 ] , $KEY_NOTIFY )
				If $AREG [ $I ] [ 2 ] Then
					_WINAPI_REGNOTIFYCHANGEKEYVALUE ( $AREG [ $I ] [ 2 ] , $REG_NOTIFY_CHANGE_LAST_SET , 1 , 1 , $HEVENT )
				EndIf
			EndIf
		Next
	EndIf
	OnAutoItExitRegister ( "CloseRegHandle" )
	If $KEEPLASTTAB Or $MOUSECLICK2CLOSETAB Or $MOUSE2SWITCHTAB Then
		ACCESSIBLEINI ( )
	EndIf
	If $HOOKBOX Then
		If $BOSSKEYM Or $KEEPLASTTAB Or $MOUSECLICK2CLOSETAB Or $MOUSE2SWITCHTAB Then
			HOOKMOUSE ( )
		EndIf
	EndIf
	If $BOSSKEY Then
		HotKeySet ( $BOSSKEY , "Bosskey" )
	EndIf
	If $BOSSKEY Or $BOSSKEYM Then
		OnAutoItExitRegister ( "ResumeWindows" )
	EndIf
	REDUCEMEMORY ( )
	AdlibRegister ( "ReduceMemory" , 300000 )
	$APPISRUNNING = 0
	While 1
		Sleep ( 500 )
		If $HWND_BROWSER Then
			$APPISRUNNING = WinExists ( $HWND_BROWSER )
		Else
			$APPISRUNNING = ProcessExists ( $APPPID_BROWSER )
		EndIf
		If Not $APPISRUNNING Then
			$APPPID_BROWSER = APPISRUNNING ( $CHROMEPATH )
			If Not $APPPID_BROWSER Then
				If $TABPLUS Then
					If $MOUSECLICK2CLOSETAB Or $MOUSE2SWITCHTAB Then
						If ProcessExists ( "TabPlus.exe" ) Then ProcessClose ( "TabPlus.exe" )
						If ProcessExists ( "AutoHotkey.exe" ) Then ProcessClose ( "AutoHotkey.exe" )
					EndIf
				EndIf
				If ProcessExists ( "MouseInc.exe" ) And $MOUSEINCB = 1 Then ProcessClose ( "MouseInc.exe" )
				ExitLoop
			EndIf
			$APPISRUNNING = 1
			$HWND_BROWSER = GETHWNDBYPID ( $APPPID_BROWSER , "MozillaWindowClass" )
		EndIf
		If $TASKBARLASTCHANGE Then
			CHECKFIREFOXPINNEDPROGRAMS ( $CHROMEPATH )
		EndIf
		If $HEVENT And Not _WINAPI_WAITFORSINGLEOBJECT ( $HEVENT , 0 ) Then
			Sleep ( 500 )
			FIREFOXCHECKDEFAULTBROWSER ( $CHROMEPATH )
			For $I = 0 To UBound ( $AREG ) - 1
				If $AREG [ $I ] [ 2 ] Then
					_WINAPI_REGNOTIFYCHANGEKEYVALUE ( $AREG [ $I ] [ 2 ] , $REG_NOTIFY_CHANGE_LAST_SET , 1 , 1 , $HEVENT )
				EndIf
			Next
		EndIf
	WEnd
Else
	$PORTABLEPARAM = "--user-data-dir=""" & $USERDATADIR & """"
	If $CACHEDIR <> "" Then
		$CACHEDIR = FULLPATH ( $CACHEDIR )
		$PORTABLEPARAM &= " --disk-cache-dir=""" & $CACHEDIR & """"
	EndIf
	If $CACHESIZE <> 0 Then
		$PORTABLEPARAM &= " --disk-cache-size=" & $CACHESIZE
	EndIf
	$CHROMEISRUNNING = APPISRUNNING ( $CHROMEPATH )
	If Not $CHROMEISRUNNING And FileExists ( $CHROMEDIR & "\~updated" ) Then
		APPLYUPDATE ( )
	EndIf
	If $GREENCHROME = 1 Then
		$GREENCHROMEDLL = $CHROMEDIR & "\GreenChrome.dll"
		$GREENCHROMEINI = $CHROMEDIR & "\GreenChrome.ini"
		If FileExists ( $GREENCHROMEDLL ) Then
			If Not FileExists ( $GREENCHROMEINI ) Then
				$MSG = $NOTFOUND & """" & $GREENCHROMEINI & """" & $PLEASECHECK
				MsgBox ( 64 , "MyBrowser" , $MSG )
				Exit
			EndIf
		Else
			If FileExists ( $GREENCHROMEINI ) Then
				$MSG = $NOTFOUND & """" & $GREENCHROMEDLL & """" & $PLEASECHECK
				MsgBox ( 64 , "MyBrowser" , $MSG )
			Else
				$MSG = $NOTFOUND & """" & $GREENCHROMEDLL & """" & $AND & """" & $GREENCHROMEINI & """" & $PLEASECHECK
				MsgBox ( 64 , "MyBrowser" , $MSG )
			EndIf
			Exit
		EndIf
		If FileExists ( $CHROMEPATH & "~" ) Then FileDelete ( $CHROMEPATH & "~" )
		If FileExists ( $CHROMEPATH & "#" ) Then FileDelete ( $CHROMEPATH & "#" )
	EndIf
	If $CHROMEPLUSPLUS = 1 Then
		$CHROMEPLUSPLUSDLL = $CHROMEDIR & "\Chrome++.dll"
		$CHROMEPLUSPLUSINI = $CHROMEDIR & "\Chrome++.ini"
		If FileExists ( $CHROMEPLUSPLUSDLL ) Then
			If Not FileExists ( $CHROMEPLUSPLUSINI ) Then
				$MSG = $NOTFOUND & $CHROMEPLUSPLUSINI & $PLEASECHECK
				MsgBox ( 64 , "MyBrowser" , $MSG )
				Exit
			EndIf
		Else
			If FileExists ( $CHROMEPLUSPLUSINI ) Then
				$MSG = $NOTFOUND & """" & $CHROMEPLUSPLUSDLL & """" & $PLEASECHECK
				MsgBox ( 64 , "MyBrowser" , $MSG )
			Else
				$MSG = $NOTFOUND & """" & $CHROMEPLUSPLUSDLL & """" & $AND & """" & $CHROMEPLUSPLUSINI & """" & $PLEASECHECK
				MsgBox ( 64 , "MyBrowser" , $MSG )
			EndIf
			Exit
		EndIf
		If FileExists ( $CHROMEPATH & "~" ) Then FileDelete ( $CHROMEPATH & "~" )
		If FileExists ( $CHROMEPATH & "#" ) Then FileDelete ( $CHROMEPATH & "#" )
	EndIf
	If $MOUSEINCA = 1 Then
		MOUSEINC ( )
	Else
		If FileExists ( $CHROMEDIR & "\MouseInc.exe" ) Then FileDelete ( $CHROMEDIR & "\MouseInc.exe" )
		If FileExists ( $CHROMEDIR & "\MouseInc.Settings.zip" ) Then FileDelete ( $CHROMEDIR & "\MouseInc.Settings.zip" )
		If FileExists ( $CHROMEDIR & "\MouseInc.json" ) Then FileDelete ( $CHROMEDIR & "\MouseInc.json" )
	EndIf
	If $TABPLUS = 1 Then
		If $MOUSECLICK2CLOSETAB Or $MOUSE2SWITCHTAB Then
			TABPLUS ( )
		EndIf
	Else
		If FileExists ( $CHROMEDIR & "\TabPlus.exe" ) Then FileDelete ( $CHROMEDIR & "\TabPlus.exe" )
		If FileExists ( $CHROMEDIR & "\TabPlus.ini" ) Then FileDelete ( $CHROMEDIR & "\TabPlus.ini" )
	EndIf
	; --with-greenchrome only means something when the DLL was injected. The default
	; parameters carry the switch even for a browser that never had it, so drop it
	; rather than claim a feature that is not there.
	If StringInStr ( $PARAMS , "--with-greenchrome" ) And Not FileExists ( $CHROMEDIR & "\GreenChrome.dll" ) Then
		$PARAMS = StringStripWS ( StringRegExpReplace ( $PARAMS , "(?i)--with-greenchrome\s*" , "" ) , 3 )
	EndIf
	$APPPID_BROWSER = Run ( """" & $CHROMEPATH & """ " & $PORTABLEPARAM & " " & $PARAMS , $CHROMEDIR )
	FileChangeDir ( @ScriptDir )
	CREATESETTINGSSHORTCUT ( @ScriptDir & "\" & $APPNAME & ".vbs" )
	If @Compiled Then
		$LIST = ProcessList ( StringRegExpReplace ( @AutoItExe , ".*\\" , "" ) )
		For $I = 1 To $LIST [ 0 ] [ 0 ]
			If $LIST [ $I ] [ 1 ] <> @AutoItPID And GETPROCPATH ( $LIST [ $I ] [ 1 ] ) = @AutoItExe Then
				Exit
			EndIf
		Next
	EndIf
	If $EXAPP <> "" Then
		$AEXAPP = StringSplit ( $EXAPP , "||" , 1 )
		ReDim $AEXAPPPID [ $AEXAPP [ 0 ] + 1 ]
		$AEXAPPPID [ 0 ] = $AEXAPP [ 0 ]
		For $I = 1 To $AEXAPP [ 0 ]
			$MATCH = StringRegExp ( $AEXAPP [ $I ] , "^""(.*?)"" *(.*)" , 1 )
			If @error Then
				$FILE = $AEXAPP [ $I ]
				$ARGS = ""
			Else
				$FILE = $MATCH [ 0 ]
				$ARGS = $MATCH [ 1 ]
			EndIf
			$FILE = FULLPATH ( $FILE )
			$AEXAPPPID [ $I ] = ProcessExists ( StringRegExpReplace ( $FILE , ".*\\" , "" ) )
			If Not $AEXAPPPID [ $I ] And FileExists ( $FILE ) Then
				$AEXAPPPID [ $I ] = ShellExecute ( $FILE , $ARGS , StringRegExpReplace ( $FILE , "\\[^\\]+$" , "" ) )
			EndIf
		Next
	EndIf
	If $CHECKDEFAULTBROWSER Then
		CHECKDEFAULTBROWSER ( $CHROMEPATH )
	EndIf
	WinWait ( "[REGEXPCLASS:(?i)Chrome; REGEXPTITLE:\S+]" , "" , 10 )
	For $I = 1 To 5
		$HWND_BROWSER = GETHWNDBYPID ( $APPPID_BROWSER , "Chrome" , "\S+" )
		If $HWND_BROWSER Then ExitLoop
		Sleep ( 2000 )
	Next
	Global $APPUSERMODELID
	If FileExists ( $TASKBARDIR ) Then
		$APPUSERMODELID = _WINDOWAPPID ( $HWND_BROWSER )
		CHECKPINNEDPROGRAMS ( $CHROMEPATH )
	EndIf
	If Not $RUNINBACKGROUND Then
		UPDATECHECK ( )
		Exit
	EndIf
	If $CHECKDEFAULTBROWSER Then
		$HEVENT_REG = _WINAPI_CREATEEVENT ( )
		For $I = 0 To UBound ( $AREG ) - 1
			If $AREG [ $I ] [ 1 ] Then
				$AREG [ $I ] [ 2 ] = _WINAPI_REGOPENKEY ( $AREG [ $I ] [ 0 ] , $AREG [ $I ] [ 1 ] , $KEY_NOTIFY )
				If $AREG [ $I ] [ 2 ] Then
					_WINAPI_REGNOTIFYCHANGEKEYVALUE ( $AREG [ $I ] [ 2 ] , $REG_NOTIFY_CHANGE_LAST_SET , 1 , 1 , $HEVENT_REG )
				EndIf
			EndIf
		Next
		OnAutoItExitRegister ( "CloseRegHandle" )
	EndIf
	If $KEEPLASTTAB Or $MOUSECLICK2CLOSETAB Or $MOUSE2SWITCHTAB Then
		ACCESSIBLEINI ( )
	EndIf
	If $HOOKBOX Then
		If $BOSSKEYM Or $KEEPLASTTAB Or $MOUSECLICK2CLOSETAB Or $MOUSE2SWITCHTAB Then
			HOOKMOUSE ( )
		EndIf
	EndIf
	If $BOSSKEY Then
		HotKeySet ( $BOSSKEY , "Bosskey" )
	EndIf
	If $BOSSKEY Or $BOSSKEYM Then
		OnAutoItExitRegister ( "ResumeWindows" )
	EndIf
	If StringInStr ( IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) , "Chrome" ) Or StringInStr ( IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) , "Chromium" ) Or StringInStr ( IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) , "Brave" ) Or StringInStr ( IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) , "Edge" ) Then
		If StringInStr ( IniRead ( $INIFILE , "Settings" , "FirstUpdateCheck" , "" ) , 1 ) Then
			IniWrite ( $INIFILE , "Settings" , "FirstUpdateCheck" , 0 )
		Else
			AdlibRegister ( "UpdateCheck" , 10000 )
		EndIf
	EndIf
	REDUCEMEMORY ( )
	$APPISRUNNING = 1
	While 1
		Sleep ( 500 )
		If $HWND_BROWSER Then
			$APPISRUNNING = WinExists ( $HWND_BROWSER )
		Else
			$APPISRUNNING = ProcessExists ( $APPPID_BROWSER )
		EndIf
		If Not $APPISRUNNING Then
			$APPPID_BROWSER = APPISRUNNING ( $CHROMEPATH )
			If Not $APPPID_BROWSER Then
				If $TABPLUS Then
					If $MOUSECLICK2CLOSETAB Or $MOUSE2SWITCHTAB Then
						If ProcessExists ( "TabPlus.exe" ) Then ProcessClose ( "TabPlus.exe" )
						If ProcessExists ( "AutoHotkey.exe" ) Then ProcessClose ( "AutoHotkey.exe" )
					EndIf
				EndIf
				If ProcessExists ( "MouseInc.exe" ) And $MOUSEINCB = 1 Then ProcessClose ( "MouseInc.exe" )
				ExitLoop
			EndIf
			$APPISRUNNING = 1
			$HWND_BROWSER = GETHWNDBYPID ( $APPPID_BROWSER , "Chrome" , "\S+" )
		EndIf
		If $TASKBARLASTCHANGE Then
			CHECKPINNEDPROGRAMS ( $CHROMEPATH )
		EndIf
		If $HEVENT_REG And Not _WINAPI_WAITFORSINGLEOBJECT ( $HEVENT_REG , 0 ) Then
			Sleep ( 50 )
			CHECKDEFAULTBROWSER ( $CHROMEPATH )
			For $I = 0 To UBound ( $AREG ) - 1
				If $AREG [ $I ] [ 2 ] Then
					_WINAPI_REGNOTIFYCHANGEKEYVALUE ( $AREG [ $I ] [ 2 ] , $REG_NOTIFY_CHANGE_LAST_SET , 1 , 1 , $HEVENT_REG )
				EndIf
			Next
		EndIf
	WEnd
EndIf
If $EXAPPAUTOEXIT And $EXAPP <> "" Then
	$CMD = ""
	For $I = 1 To $AEXAPPPID [ 0 ]
		If Not $AEXAPPPID [ $I ] Then ContinueLoop
		$CMD &= " /PID " & $AEXAPPPID [ $I ]
	Next
	If $CMD Then
		$CMD = "taskkill" & $CMD & " /T /F"
		Run ( @ComSpec & " /c " & $CMD , "" , @SW_HIDE )
	EndIf
EndIf
If $EXAPP2 <> "" Then
	$AEXAPP2 = StringSplit ( $EXAPP2 , "||" , 1 )
	For $I = 1 To $AEXAPP2 [ 0 ]
		$MATCH = StringRegExp ( $AEXAPP2 [ $I ] , "^""(.*?)"" *(.*)" , 1 )
		If @error Then
			$FILE = $AEXAPP2 [ $I ]
			$ARGS = ""
		Else
			$FILE = $MATCH [ 0 ]
			$ARGS = $MATCH [ 1 ]
		EndIf
		$FILE = FULLPATH ( $FILE )
		If Not ProcessExists ( StringRegExpReplace ( $FILE , ".*\\" , "" ) ) Then
			If FileExists ( $FILE ) Then
				ShellExecute ( $FILE , $ARGS , StringRegExpReplace ( $FILE , "\\[^\\]+$" , "" ) )
			EndIf
		EndIf
	Next
EndIf
If 0 Then
	GET_LATEST_CHROME_VER ( "win" , "Chrome" , "Stable" )
	DOWNLOAD_CHROME ( "" , "" )
EndIf
Exit
Func MOUSEINC ( )
	$MOUSEINC1 = $CHROMEDIR & "\MouseInc.exe"
	$MOUSEINC2 = $CHROMEDIR & "\MouseInc.json"
	$MOUSEINC3 = $CHROMEDIR & "\MouseInc.Settings.zip"
	If Not FileExists ( $MOUSEINC1 ) Then FileInstall ( "MouseInc.exe" , $MOUSEINC1 , 1 )
	If Not FileExists ( $MOUSEINC2 ) Then FileInstall ( "MouseInc.json" , $MOUSEINC2 , 1 )
	If Not FileExists ( $MOUSEINC3 ) Then FileInstall ( "MouseInc.Settings.zip" , $MOUSEINC3 , 1 )
	$CMD = "cd /d """ & $CHROMEDIR & """ && start /b MouseInc.exe"
	If Not ProcessExists ( "MouseInc.exe" ) Then Run ( @ComSpec & " /c " & $CMD , "" , @SW_HIDE )
EndFunc
Func MOUSE_EVENT ( $HGUI , $MSGID , $WPARAM , $LPARAM )
	$X = BitAND ( $LPARAM , 65535 )
	$Y = BitShift ( $LPARAM , 16 )
	$BLOCKED = BitAND ( $MSGID , 1 )
	$EVENT = BitAND ( $MSGID , 4294967294 )
	If WinGetProcess ( $WPARAM ) <> $APPPID_BROWSER Then
		If $BLOCKED Then
			PASSMOUSEEVENT ( $EVENT )
		EndIf
		Return
	EndIf
	$TPOINT = DllStructCreate ( $TAGPOINT )
	$TPOINT .X = $X
	$TPOINT .Y = $Y
	$HWND = _WINAPI_WINDOWFROMPOINT ( $TPOINT )
	$CLASS = _WINAPI_GETCLASSNAME ( $HWND )
	If $EVENT = $AU3_RCLICK And _ISPRESSED ( "10" ) Then
		If $BLOCKED Then
			PASSMOUSEEVENT ( $EVENT )
		EndIf
		Return
	EndIf
	Local $BLOCKEVENT = 0
	If $CLASS = "Chrome_RenderWidgetHostHWND" Then
		If $EVENT = $BOSSKEYM Then
			If $BLOCKED Then
				DllCall ( $HHOOKDLL , "int" , "IgnoreEvents" , "int" , 1 )
				Switch $EVENT
				Case $AU3_RDCLICK , $AU3_RDROP
					MouseUp ( "left" )
				Case $AU3_MDROP
					MouseUp ( "middle" )
				Case $AU3_MDCLICK
					MouseDown ( "middle" )
				EndSwitch
				Sleep ( 50 )
				DllCall ( $HHOOKDLL , "int" , "IgnoreEvents" , "int" , 0 )
				$BLOCKEVENT = 1
			EndIf
			BOSSKEY ( )
		EndIf
	ElseIf $CLASS = "Chrome_WidgetWin_1" Then
		If ( $KEEPLASTTAB And ( $EVENT = $AU3_MCLICK Or $EVENT = $AU3_LCLICK ) ) Or StringInStr ( $MOUSECLICK2CLOSETAB , $EVENT ) Or StringInStr ( $MOUSE2SWITCHTAB , $EVENT ) Then
			$BLOCKEVENT = TABPROCESS ( $HWND , $EVENT , $X , $Y )
		EndIf
	EndIf
	If $BLOCKED And Not $BLOCKEVENT Then
		PASSMOUSEEVENT ( $EVENT )
	EndIf
EndFunc
Func PASSMOUSEEVENT ( $EVENT )
	DllCall ( $HHOOKDLL , "int" , "IgnoreEvents" , "int" , 1 )
	Switch $EVENT
	Case $AU3_LCLICK , $AU3_LDROP
		MouseUp ( "left" )
	Case $AU3_LDCLICK
		MouseDown ( "left" )
	Case $AU3_RCLICK , $AU3_RDCLICK , $AU3_RDROP
		MouseUp ( "right" )
	Case $AU3_MCLICK , $AU3_MDROP
		MouseUp ( "middle" )
	Case $AU3_MDCLICK
		MouseDown ( "middle" )
	Case $AU3_XCLICK , $AU3_XDROP
		_WINAPI_MOUSE_EVENT ( $MOUSEEVENTF_XUP )
	Case $AU3_XDCLICK
		_WINAPI_MOUSE_EVENT ( $MOUSEEVENTF_XDOWN )
	EndSwitch
	Sleep ( 50 )
	DllCall ( $HHOOKDLL , "int" , "IgnoreEvents" , "int" , 0 )
EndFunc
Func TABPLUS ( )
	$TABPLUS = $CHROMEDIR & "\TabPlus.exe"
	If Not FileExists ( $TABPLUS ) Then FileInstall ( "TabPlus.exe" , $TABPLUS , 1 )
	$INIFILE1 = $CHROMEDIR & "\TabPlus.ini"
	If Not FileExists ( $INIFILE1 ) Then FileInstall ( "TabPlus.ini" , $INIFILE1 , 1 )
	$CMD = "cd /d """ & $CHROMEDIR & """ && start /b TabPlus.exe"
	If Not ProcessExists ( "TabPlus.exe" ) Then Run ( @ComSpec & " /c " & $CMD , "" , @SW_HIDE )
EndFunc
Func EDGEDOWNLOAD ( )
	$EDGEDOWNLOAD = MsgBox ( 64 + 4 , "MyBrowser" , StringFormat ( LANG ( "Update" , "edgedownload" , "Do you want to open the Edge web download link?" ) ) , 0 , $HSETTINGS )
	If $EDGEDOWNLOAD = 6 Then ShellExecute ( "https://www.microsoft.com/edge" )
EndFunc
Func HOOKMOUSE ( )
	Local $HOOKDLL , $IPID = 0
	$HOOKDLL = $CHROMEDIR & "\hook.dll"
	If _WINAPI_GETBINARYTYPE ( $CHROMEPATH ) Then
		Switch @extended
		Case $SCS_32BIT_BINARY
			If Not FileExists ( $HOOKDLL ) Then FileInstall ( "hook.dll" , $HOOKDLL , 1 )
		Case $SCS_64BIT_BINARY
			If Not FileExists ( $HOOKDLL ) Then FileInstall ( "hook64.dll" , $HOOKDLL , 1 )
		EndSwitch
	EndIf
	$HHOOKDLL = DllOpen ( $HOOKDLL )
	If $HHOOKDLL = - 1 Then Return
	OnAutoItExitRegister ( "UnhookMouse" )
	$HHOOKLIB = _WINAPI_LOADLIBRARY ( $HOOKDLL )
	$MOUSEHOOKPROC = _WINAPI_GETPROCADDRESS ( $HHOOKLIB , "MouseProc" )
	If Not $MOUSEHOOKPROC Then Return
	$ITHREAD = _WINAPI_GETWINDOWTHREADPROCESSID ( $HWND_BROWSER , $IPID )
	$HMOUSEHOOK = _WINAPI_SETWINDOWSHOOKEX ( $WH_MOUSE , $MOUSEHOOKPROC , $HHOOKLIB , $ITHREAD )
	Local $EVENTS = "|" & $BOSSKEYM & "|" & $MOUSECLICK2CLOSETAB
	If $KEEPLASTTAB Then
		$EVENTS &= "|" & $AU3_MCLICK
	EndIf
	$EVENTS &= "|" & $MOUSE2SWITCHTAB
	Local $BLOCKEVENTS = $AU3_RCLICK & "|" & $AU3_RDCLICK & "|" & $AU3_RDROP & "|" & $AU3_MCLICK
	DllCall ( $HHOOKDLL , "int" , "SetValuesMouse" , "hwnd" , $__HWND_VARS , "hwnd" , $HMOUSEHOOK )
	DllCall ( $HHOOKDLL , "int" , "MouseEvents" , "str" , $EVENTS )
	DllCall ( $HHOOKDLL , "int" , "BlockEvents" , "str" , $BLOCKEVENTS )
	GUIRegisterMsg ( $AU3_LDCLICK , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_LDCLICK + 1 , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_LDROP , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_LDROP + 1 , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_RCLICK , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_RCLICK + 1 , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_RDCLICK , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_RDCLICK + 1 , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_RDROP , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_RDROP + 1 , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_MCLICK , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_MCLICK + 1 , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_MDCLICK , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_MDCLICK + 1 , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_MDROP , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_MDROP + 1 , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_XCLICK , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_XCLICK + 1 , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_XDCLICK , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_XDCLICK + 1 , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_XDROP , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_XDROP + 1 , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_WHEELUP , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_WHEELUP + 1 , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_WHEELDOWN , "Mouse_Event" )
	GUIRegisterMsg ( $AU3_WHEELDOWN + 1 , "Mouse_Event" )
EndFunc
Func UNHOOKMOUSE ( )
	_WINAPI_UNHOOKWINDOWSHOOKEX ( $HMOUSEHOOK )
	_WINAPI_FREELIBRARY ( $HHOOKLIB )
	DllClose ( $HHOOKDLL )
EndFunc
Func TABPROCESS ( $HWND , $ACTION = $AU3_RCLICK , $MOUSEX = 0 , $MOUSEY = 0 )
	Local $PACC , $OACC , $TVARCHILD
	ACCESSIBLEOBJECTFROMPOINT ( $MOUSEX , $MOUSEY , $PACC , $TVARCHILD )
	If @error Then Return
	$OACC = ObjCreateInterface ( $PACC , $SIID_IACCESSIBLE , $DTAGIACCESSIBLE )
	If Not IsObj ( $OACC ) Then Return
	Local $IROLE , $ATAB [ 2 ]
	$OACC .get_accRole ( 0 , $IROLE )
	If $IROLE = $ROLE_SYSTEM_PAGETAB Then
		Dim $ATAB [ 2 ] = [ $PACC , $OACC ]
	ElseIf $IROLE <> $ROLE_SYSTEM_STATICTEXT And $IROLE <> $ROLE_SYSTEM_PUSHBUTTON Then
		Return
	EndIf
	If Not IsObj ( $ATAB [ 1 ] ) Then
		$ATAB = ACCESSIBLEPARENT ( $OACC , $ROLE_SYSTEM_PAGETAB , 1 )
		If Not IsArray ( $ATAB ) Then
			Return
		EndIf
	EndIf
	If $ACTION = $AU3_WHEELUP Then
		Send ( "^{PGUP}" )
		Return
	ElseIf $ACTION = $AU3_WHEELDOWN Then
		Send ( "^{PGDN}" )
		Return
	EndIf
	Local $ITAB = 0
	$ATABLIST = ACCESSIBLEPARENT ( $ATAB [ 1 ] , $ROLE_SYSTEM_PAGETABLIST , 1 )
	If Not IsArray ( $ATABLIST ) Or $ATABLIST [ 1 ] .get_accChildCount ( $ITAB ) Or Not $ITAB Then
		Return
	EndIf
	$ITAB -= 1
	If $ITAB > 1 Then
		If $ACTION = $AU3_LDCLICK Or $ACTION = $AU3_RCLICK Then
			DllCall ( $HHOOKDLL , "int" , "IgnoreEvents" , "int" , 1 )
			$POS = MouseGetPos ( )
			MouseMove ( $MOUSEX , $MOUSEY , 0 )
			MouseClick ( "middle" , $MOUSEX , $MOUSEY , 1 , 0 )
			MouseMove ( $POS [ 0 ] , $POS [ 1 ] , 0 )
			Sleep ( 10 )
			DllCall ( $HHOOKDLL , "int" , "IgnoreEvents" , "int" , 0 )
			Return 1
		EndIf
		Return
	EndIf
	If $KEEPLASTTAB Then
		Send ( "^t" )
		Sleep ( 50 )
	EndIf
	If $ACTION = $AU3_LDCLICK Or $ACTION = $AU3_RCLICK Then
		DllCall ( $HHOOKDLL , "int" , "IgnoreEvents" , "int" , 1 )
		$POS = MouseGetPos ( )
		MouseMove ( $MOUSEX , $MOUSEY , 0 )
		MouseClick ( "middle" , $MOUSEX , $MOUSEY , 1 , 0 )
		MouseMove ( $POS [ 0 ] , $POS [ 1 ] , 0 )
		Sleep ( 10 )
		DllCall ( $HHOOKDLL , "int" , "IgnoreEvents" , "int" , 0 )
	EndIf
	If $ACTION = $AU3_RCLICK Then
		Return 1
	EndIf
EndFunc
Func BOSSKEY ( )
	Local $I   ; loop counter
	Local $ALIST , $PID
	If $CHROMEISHIDDEN Then
		RESUMEWINDOWS ( )
	Else
		$ALIST = WinList ( "[REGEXPCLASS:(?i)Chrome; REGEXPTITLE:\S+]" )
		If $ALIST [ 0 ] [ 0 ] < 1 Then Return
		For $I = 1 To $ALIST [ 0 ] [ 0 ]
			If BitAND ( WinGetState ( $ALIST [ $I ] [ 1 ] ) , 2 ) Then
				$PID = WinGetProcess ( $ALIST [ $I ] [ 1 ] )
				If $PID = $APPPID_BROWSER Then
					WinSetState ( $ALIST [ $I ] [ 1 ] , "" , @SW_HIDE )
					$CHROMEISHIDDEN = 1
				EndIf
			EndIf
		Next
		If VERSIONCOMPARE ( $WINVERSION , "6.1" ) >= 0 Then
			AUDIO_SETAPPMUTE ( $APPPID_BROWSER , 1 )
		EndIf
		If $HIDE2TRAY Then
			TraySetIcon ( $CHROMEPATH )
			TraySetOnEvent ( $TRAY_EVENT_PRIMARYDOWN , "ResumeWindows" )
			TraySetState ( 1 )
			TraySetToolTip ( StringFormat ( LANG ( "GUI" , "UnhideChrome" , "Browser is hidden\nClick to unhide Browser" ) , 0 ) )
		EndIf
	EndIf
EndFunc
Func RESUMEWINDOWS ( )
	Local $I   ; loop counter
	If $HIDE2TRAY Then
		TraySetOnEvent ( $TRAY_EVENT_PRIMARYDOWN , "" )
		TraySetToolTip ( )
		TraySetIcon ( )
		TraySetState ( 2 )
	EndIf
	Local $ALIST , $PID
	$ALIST = WinList ( "[REGEXPCLASS:(?i)Chrome; REGEXPTITLE:\S+]" )
	If $ALIST [ 0 ] [ 0 ] < 1 Then Return
	For $I = 1 To $ALIST [ 0 ] [ 0 ]
		If Not BitAND ( WinGetState ( $ALIST [ $I ] [ 1 ] ) , 2 ) Then
			$PID = WinGetProcess ( $ALIST [ $I ] [ 1 ] )
			If $PID = $APPPID_BROWSER Or GETPROCPATH ( $PID ) = $CHROMEPATH Then
				WinSetState ( $ALIST [ $I ] [ 1 ] , "" , @SW_SHOW )
			EndIf
		EndIf
	Next
	$CHROMEISHIDDEN = 0
	If VERSIONCOMPARE ( $WINVERSION , "6.1" ) >= 0 Then
		AUDIO_SETAPPMUTE ( $APPPID_BROWSER , 0 )
	EndIf
EndFunc
Func LANGCHECK ( )
	; English only. A Lang\<code>.ini the user drops in is still honoured.
	Local $LNGFILE = ""
	If FileExists ( @ScriptDir & "\Lang\en-US.ini" ) Then $LNGFILE = @ScriptDir & "\Lang\en-US.ini"
	If Not FileExists ( @ScriptDir & "\Lang" ) Then DirCreate ( @ScriptDir & "\Lang\" )
	If $LNGFILE = "" Then $LNGFILE = @ScriptDir & "\Lang\en-US.ini"
	If Not FileExists ( $LNGFILE ) Or IniRead ( $LNGFILE , "Lang" , "Version" , "" ) <> $APPVERSION Then
		FileInstall ( "en-US.ini" , $LNGFILE , 1 )
	EndIf
	Return $LNGFILE
EndFunc

Func LANG ( $SECTION , $KEY , $DEFALTSTR )
	If Not $LANGFILE Then
		Return $DEFALTSTR
	Else
		Return IniRead ( $LANGFILE , $SECTION , $KEY , $DEFALTSTR )
	EndIf
EndFunc
Func GETIEPROXY ( ByRef $SEVER , ByRef $PORT )
	$SEVER = ""
	$PORT = ""
	Local $AIEPROXY = _WINHTTPGETIEPROXYCONFIGFORCURRENTUSER ( )
	If Not @error Then
		$SPROXY = $AIEPROXY [ 2 ]
		If Not $SPROXY And $AIEPROXY [ 1 ] Then
			$PACADDRESS = $AIEPROXY [ 1 ]
			Local $WINHTTP_AUTOPROXY_OPTIONS = DllStructCreate ( "dword dwFlags;" & "dword dwAutoDetectFlags;" & "ptr lpszAutoConfigUrl;" & "ptr lpvReserved;" & "dword dwReserved;" & "dword fAutoLogonIfChallenged;" )
			Local $WINHTTP_PROXY_INFO = DllStructCreate ( "dword AccessType;ptr Proxy;ptr ProxyBypass" )
			DllStructSetData ( $WINHTTP_AUTOPROXY_OPTIONS , "dwFlags" , $WINHTTP_AUTOPROXY_CONFIG_URL )
			DllStructSetData ( $WINHTTP_AUTOPROXY_OPTIONS , "dwAutoDetectFlags" , BitOR ( $WINHTTP_AUTO_DETECT_TYPE_DHCP , $WINHTTP_AUTO_DETECT_TYPE_DNS_A ) )
			Local $TPACADDRESS = DllStructCreate ( "wchar[" & StringLen ( $PACADDRESS ) + 1 & "]" )
			DllStructSetData ( $TPACADDRESS , 1 , $PACADDRESS )
			DllStructSetData ( $WINHTTP_AUTOPROXY_OPTIONS , "lpszAutoConfigUrl" , DllStructGetPtr ( $TPACADDRESS ) )
			Local $HOPEN = _WINHTTPOPEN ( )
			$URL = "https://www.google.com"
			Local $ACALL = DllCall ( $HWINHTTPDLL__WINHTTP , "bool" , "WinHttpGetProxyForUrl" , "handle" , $HOPEN , "wstr" , $URL , "struct*" , DllStructGetPtr ( $WINHTTP_AUTOPROXY_OPTIONS ) , "struct*" , DllStructGetPtr ( $WINHTTP_PROXY_INFO ) )
			_WINHTTPCLOSEHANDLE ( $HOPEN )
			Local $PPROXY = DllStructGetData ( $WINHTTP_PROXY_INFO , "Proxy" )
			$SPROXY = DllStructGetData ( DllStructCreate ( "wchar[" & _WINAPI_STRINGLENW ( $PPROXY ) & "]" , $PPROXY ) , 1 )
		EndIf
		Local $MATCH
		If StringInStr ( $SPROXY , "https=" ) Then
			$MATCH = StringRegExp ( $SPROXY , "(?i)https=(\S+?:\d+)" , 1 )
			If Not @error Then $SPROXY = $MATCH [ 0 ]
		ElseIf StringInStr ( $SPROXY , "http=" ) Then
			$MATCH = StringRegExp ( $SPROXY , "(?i)http=(\S+?:\d+)" , 1 )
			If Not @error Then $SPROXY = $MATCH [ 0 ]
		EndIf
		$POS = StringInStr ( $SPROXY , ":" )
		If $POS Then
			$SEVER = StringLeft ( $SPROXY , $POS - 1 )
			$PORT = StringMid ( $SPROXY , $POS + 1 )
		EndIf
	EndIf
EndFunc
Func GETHWNDBYPID ( $PID , $CLASS = ".*" , $TITLE = ".*" )
	Local $I   ; loop counter
	$LIST = WinList ( "[REGEXPCLASS:(?i)" & $CLASS & "; REGEXPTITLE:(?i)" & $TITLE & "]" )
	For $I = 1 To $LIST [ 0 ] [ 0 ]
		If Not BitAND ( WinGetState ( $LIST [ $I ] [ 1 ] ) , 2 ) Then ContinueLoop
		If $PID = WinGetProcess ( $LIST [ $I ] [ 1 ] ) Then
			Return $LIST [ $I ] [ 1 ]
		EndIf
	Next
EndFunc
Func CLOSEREGHANDLE ( )
	Local $I   ; loop counter
	If $HEVENT_REG Then
		_WINAPI_CLOSEHANDLE ( $HEVENT_REG )
		For $I = 0 To UBound ( $AREG ) - 1
			_WINAPI_REGCLOSEKEY ( $AREG [ $I ] [ 2 ] )
		Next
	EndIf
	IniWrite ( $INIFILE , "Settings" , "LastChromePath" , $CHROMEPATH )
	IniWrite ( $INIFILE , "Settings" , "LastUserDataDir" , $USERDATADIR )
EndFunc
Func UPDATECHECK ( )
	Local $UPDATED , $VAR
	If $APPUPDATE <> 0 And _DATEDIFF ( "h" , $APPUPDATELASTCHECK , _NOWCALC ( ) ) >= 24 Then
		CHECKAPPUPDATE ( )
	EndIf
	If $UPDATEINTERVAL >= 0 Then
		If $UPDATEINTERVAL = 0 Then
			$UPDATED = UPDATECHROME ( $CHROMEPATH , $CHANNEL )
		Else
			Local $VAR = _DATEDIFF ( "h" , $LASTCHECKUPDATE , _NOWCALC ( ) )
			If $VAR >= $UPDATEINTERVAL Then
				$UPDATED = UPDATECHROME ( $CHROMEPATH , $CHANNEL )
			EndIf
		EndIf
		If $UPDATED And Not APPISRUNNING ( $CHROMEPATH ) Then
			If @Compiled Then
				Run ( """" & @AutoItExe & """ --restore-last-session" )
			Else
				Run ( """" & @AutoItExe & """ """ & @ScriptFullPath & """ --restore-last-session" )
			EndIf
			Exit
		EndIf
	EndIf
	If $RUNINBACKGROUND Then
		If $FIRSTUPDATECHECK Then
			AdlibRegister ( "UpdateCheck" , 300000 )
		EndIf
		REDUCEMEMORY ( )
	EndIf
EndFunc
Func CHECKPINNEDPROGRAMS ( $BROWSER_PATH )
	If Not FileExists ( $TASKBARDIR ) Then
		Return
	EndIf
	Local $FTIME = FileGetTime ( $TASKBARDIR , 0 , 1 )
	If $FTIME = $TASKBARLASTCHANGE Then
		Return
	EndIf
	$TASKBARLASTCHANGE = $FTIME
	Local $SEARCH = FileFindFirstFile ( $TASKBARDIR & "\*.lnk" )
	If $SEARCH = - 1 Then Return
	Local $FILE , $SHELLOBJ , $OBJSHORTCUT , $SHORTCUT_APPID
	$SHELLOBJ = ObjCreate ( "WScript.Shell" )
	If Not @error Then
		While 1
			$FILE = $TASKBARDIR & "\" & FileFindNextFile ( $SEARCH )
			If @error Then ExitLoop
			$OBJSHORTCUT = $SHELLOBJ .CreateShortCut ( $FILE )
			$PATH = $OBJSHORTCUT .TargetPath
			If $PATH == $BROWSER_PATH Or $PATH == @ScriptFullPath Then
				If $PATH == $BROWSER_PATH Then
					$OBJSHORTCUT .TargetPath = @ScriptFullPath
					$OBJSHORTCUT .Save
					$TASKBARLASTCHANGE = FileGetTime ( $TASKBARDIR , 0 , 1 )
				EndIf
				$SHORTCUT_APPID = _SHORTCUTAPPID ( $FILE )
				If Not $APPUSERMODELID Then
					If Not $HWND_BROWSER Then
						Sleep ( 3000 )
						$HWND_BROWSER = GETHWNDBYPID ( $APPPID_BROWSER , "Chrome" , "\S+" )
					EndIf
					$APPUSERMODELID = _WINDOWAPPID ( $HWND_BROWSER )
					If Not $APPUSERMODELID Then
						If $SHORTCUT_APPID Then
							$APPUSERMODELID = $SHORTCUT_APPID
						Else
							$APPUSERMODELID = "MyBrowser." & StringTrimLeft ( _WINAPI_HASHSTRING ( @ScriptFullPath , 0 , 16 ) , 2 )
						EndIf
						_WINDOWAPPID ( $HWND_BROWSER , $APPUSERMODELID )
					EndIf
				EndIf
				If $SHORTCUT_APPID <> $APPUSERMODELID Then
					_SHORTCUTAPPID ( $FILE , $APPUSERMODELID )
					$TASKBARLASTCHANGE = FileGetTime ( $TASKBARDIR , 0 , 1 )
				EndIf
				ExitLoop
			EndIf
		WEnd
		$OBJSHORTCUT = ""
		$SHELLOBJ = ""
	EndIf
	FileClose ( $SEARCH )
EndFunc
Func CREATESETTINGSSHORTCUT ( $FNAME )
	Local $VAR = FileRead ( $FNAME )
	If $VAR <> "CreateObject(""shell.application"").ShellExecute "".\" & @ScriptName & """, ""-set""" Then
		FileDelete ( $FNAME )
		FileWrite ( $FNAME , "CreateObject(""shell.application"").ShellExecute "".\" & @ScriptName & """, ""-set""" )
	EndIf
EndFunc
Func CHECKDEFAULTBROWSER ( $BROWSERPATH )
	Local $INTERNETCLIENT , $KEY , $I , $J , $VAR , $REGWRITEERROR = 0
	If Not $CLIENTKEY Then
		If @OSArch = "X86" Then
			Local $AROOT [ 2 ] = [ "HKCU\SOFTWARE" , $HKLM_SOFTWARE_32 ]
		Else
			Local $AROOT [ 3 ] = [ "HKCU\SOFTWARE" , $HKLM_SOFTWARE_32 , $HKLM_SOFTWARE_64 ]
		EndIf
		For $I = 0 To UBound ( $AROOT ) - 1
			$J = 1
			While 1
				$INTERNETCLIENT = RegEnumKey ( $AROOT [ $I ] & "\Clients\StartMenuInternet" , $J )
				If @error <> 0 Then ExitLoop
				$KEY = $AROOT [ $I ] & "\Clients\StartMenuInternet\" & $INTERNETCLIENT
				$VAR = RegRead ( $KEY & "\DefaultIcon" , "" )
				If StringInStr ( $VAR , $BROWSERPATH ) Then
					$CLIENTKEY = $KEY
					$PROGID = RegRead ( $CLIENTKEY & "\Capabilities\URLAssociations" , "http" )
					ExitLoop 2
				EndIf
				$J += 1
			WEnd
		Next
	EndIf
	If $CLIENTKEY Then
		$VAR = RegRead ( $CLIENTKEY & "\shell\open\command" , "" )
		If Not StringInStr ( $VAR , @ScriptFullPath ) Then
			$REGWRITEERROR += Not RegWrite ( $CLIENTKEY & "\shell\open\command" , "" , "REG_SZ" , """" & @ScriptFullPath & """" )
		EndIf
	EndIf
	If Not $PROGID Then
		$PROGID = FINDCHROMEPROGID ( $BROWSERPATH )
	EndIf
	If $PROGID Then
		$VAR = RegRead ( "HKCR\" & $PROGID & "\shell\open\command" , "" )
		If Not StringInStr ( $VAR , @ScriptFullPath ) Then
			RegWrite ( "HKCR\" & $PROGID & "\shell\open\ddeexec" , "" , "REG_SZ" , "" )
			RegDelete ( "HKCR\" & $PROGID & "\shell\open\command" , "DelegateExecute" )
			$REGWRITEERROR += Not RegWrite ( "HKCR\" & $PROGID & "\shell\open\command" , "" , "REG_SZ" , """" & @ScriptFullPath & """ -- ""%1""" )
		EndIf
		If Not $AREG [ 5 ] [ 1 ] Then
			$AREG [ 5 ] [ 1 ] = $PROGID
			$AREG [ 5 ] [ 2 ] = _WINAPI_REGOPENKEY ( $AREG [ 5 ] [ 0 ] , $AREG [ 5 ] [ 1 ] , $KEY_NOTIFY )
		EndIf
	EndIf
	Local $AASSO [ 3 ] = [ "ftp" , "http" , "https" ]
	For $I = 0 To 2
		$VAR = RegRead ( "HKCR\" & $AASSO [ $I ] & "\DefaultIcon" , "" )
		If StringInStr ( $VAR , $BROWSERPATH ) Then
			$VAR = RegRead ( "HKCR\" & $AASSO [ $I ] & "\shell\open\command" , "" )
			If Not StringInStr ( $VAR , @ScriptFullPath ) Then
				RegWrite ( "HKCR\" & $AASSO [ $I ] & "\shell\open\ddeexec" , "" , "REG_SZ" , "" )
				RegDelete ( "HKCR\" & $AASSO [ $I ] & "\shell\open\command" , "DelegateExecute" )
				$REGWRITEERROR += Not RegWrite ( "HKCR\" & $AASSO [ $I ] & "\shell\open\command" , "" , "REG_SZ" , """" & @ScriptFullPath & """ -- ""%1""" )
			EndIf
		EndIf
	Next
	If IsAdmin ( ) Then
		RegRead ( "HKLM64\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe" , "" )
		If Not @error Then
			RegWrite ( "HKLM64\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe" , "" , "REG_SZ" , @ScriptFullPath )
			RegWrite ( "HKLM64\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe" , "Path" , "REG_SZ" , @ScriptDir )
		EndIf
	EndIf
	If $REGWRITEERROR And Not _ISUACADMIN ( ) And @extended Then
		If @Compiled Then
			ShellExecute ( @ScriptName , "-SetDefaultGlobal" , @ScriptDir , "runas" )
		Else
			ShellExecute ( @AutoItExe , """" & @ScriptFullPath & """ -SetDefaultGlobal" , @ScriptDir , "runas" )
		EndIf
	EndIf
EndFunc
Func FINDCHROMEPROGID ( $BROWSERPATH )
	Local $I , $ID , $VAR
	RegRead ( "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts" , "" )
	If @error <> 1 Then
		For $I = 0 To UBound ( $AFILEASSO ) - 1
			$ID = RegRead ( "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\" & $AFILEASSO [ $I ] & "\UserChoice" , "Progid" )
			If $ID Then
				$VAR = RegRead ( "HKCR\" & $ID & "\DefaultIcon" , "" )
				If StringInStr ( $VAR , $BROWSERPATH ) Then
					Return $ID
				EndIf
			EndIf
		Next
	EndIf
	For $I = 0 To UBound ( $AFILEASSO ) - 1
		$ID = RegRead ( "HKCR\" & $AFILEASSO [ $I ] , "" )
		$VAR = RegRead ( "HKCR\" & $ID & "\DefaultIcon" , "" )
		If StringInStr ( $VAR , $BROWSERPATH ) Then
			Return $ID
		EndIf
	Next
	RegRead ( "HKCU\Software\Microsoft\Windows\Shell\Associations\UrlAssociations" , "" )
	If @error <> 1 Then
		For $I = 0 To UBound ( $AURLASSO ) - 1
			$ID = RegRead ( "HKCU\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\" & $AURLASSO [ $I ] & "\UserChoice" , "Progid" )
			If $ID Then
				$VAR = RegRead ( "HKCR\" & $ID & "\DefaultIcon" , "" )
				If StringInStr ( $VAR , $BROWSERPATH ) Then
					Return $ID
				EndIf
			EndIf
		Next
	EndIf
	Return ""
EndFunc
Func CHECKAPPUPDATE ( )
	Local $UPDATEINFO , $MATCH , $LATESTAPPVER , $MSG , $UPDATE , $URL , $UPDATED
	Local $FLAG_URL = "url" , $FLAG_UPDATE = "update"
	If @AutoItX64 Then
		$FLAG_URL &= "_x64"
	EndIf
		$FLAG_UPDATE &= "_en-US"
	$APPUPDATELASTCHECK = _NOWCALC ( )
	IniWrite ( $INIFILE , "Settings" , "AppUpdateLastCheck" , $APPUPDATELASTCHECK )
	If $PROXYTYPE = "SYSTEM" Then
		HttpSetProxy ( 0 )
	ElseIf $PROXYTYPE = "DIRECT" Or Not $PROXYSEVER Then
		HttpSetProxy ( 1 )
	Else
		HttpSetProxy ( 2 , $PROXYSEVER & ":" & $PROXYPORT )
	EndIf
	$UPDATEINFO = BinaryToString ( InetRead ( "https://raw.githubusercontent.com/drsamonline/MyChrome/master/update.txt" , 27 ) , 4 )
	$UPDATEINFO = StringStripWS ( $UPDATEINFO , 3 )
	$LANGUPDATETIPS = LANG ( "AppUpdate" , "UpdateTips" , "%s can be updated. Download now? \n\nLatest version: \t%s\nYour version: \t%s%s\n\n [Yes]: Update now [No]: Do not update (not prompted next time) [Cancel]: Do not update (will prompt next time)" )
	$LANGUPDATED = LANG ( "AppUpdate" , "Updated" , "%s updated to %s !" )
	$LANGUPDATEFAILED = LANG ( "AppUpdate" , "UpdateFailed" , "%s update failed!\n\nWhether to feedback to XiRan?" )
	$MATCH = StringRegExp ( $UPDATEINFO , "(?ism)^\W*latest=(\N+)$.*^\W*" & $FLAG_URL & "=(\N+)$.*^\W*" & $FLAG_UPDATE & "=(\N*)$" , 1 )
	If Not @error Then
		$LATESTAPPVER = $MATCH [ 0 ]
		$URL = $MATCH [ 1 ]
		$UPDATE = StringReplace ( $MATCH [ 2 ] , "\n" , @CRLF )
		If VERSIONCOMPARE ( $LATESTAPPVER , $APPVERSION ) > 0 Then
			If IsHWnd ( $HSETTINGS ) Then
				$MSG = 6
			ElseIf IniRead ( $INIFILE , "Settings" , "SilentUpdateCheck" , "0" ) = "1" Then
				; B8: notify instead of interrupting. The user updates from Settings when ready.

				TrayTip ( "MyBrowser" , StringFormat ( LANG ( "AppUpdate" , "UpdateAvailableTip" , "MyBrowser %s is available — update from Settings." ) , "MyBrowser" , $LATESTAPPVER ) , 10 , 1 )
				$MSG = 7
			Else
				$MSG = MsgBox ( 68 , "MyBrowser" , StringFormat ( $LANGUPDATETIPS , "MyBrowser" , $APPVERSION , $LATESTAPPVER , $UPDATE ) )
			EndIf
			If $MSG = 6 Then
				Local $SMIRROR = "" , $SHASH = ""
				Local $SHASHKEY = "sha256" & StringReplace ( $FLAG_URL , "url" , "" )
				Local $AHASH = StringRegExp ( $UPDATEINFO , "(?ism)^\W*" & $SHASHKEY & "=([0-9a-fA-F]{64})$" , 1 )
				If @error Then $AHASH = StringRegExp ( $UPDATEINFO , "(?ism)^\W*sha256=([0-9a-fA-F]{64})$" , 1 )
				If Not @error Then $SHASH = $AHASH [ 0 ]
				Local $AMIRROR = StringRegExp ( $UPDATEINFO , "(?ism)^\W*" & $FLAG_URL & "_mirror=(\N+)$" , 1 )
				If Not @error Then $SMIRROR = $AMIRROR [ 0 ]
				$UPDATED = UPDATEAPP ( @ScriptFullPath , $URL , $SMIRROR , $SHASH )
				If $UPDATED = 1 Then
					MsgBox ( 64 , "MyBrowser" , StringFormat ( $LANGUPDATED , "MyBrowser" , $LATESTAPPVER ) )
				ElseIf $UPDATED = 0 Then
					$MSG = MsgBox ( 20 , "MyBrowser" , StringFormat ( $LANGUPDATEFAILED , "MyBrowser" ) )
					If $MSG = 6 Then
						OPENWEBSITE ( )
					EndIf
				EndIf
			EndIf
		EndIf
	EndIf
	Return $UPDATED
EndFunc
Func UPDATEAPP ( $EXE = @ScriptFullPath , $URL = "" , $MIRROR = "" , $SHA256 = "" )
	Local $TEMP = @ScriptDir & "\MyBrowser_temp"
	Local $FILE = $TEMP & "\MyBrowser.7z"
	Local $IBYTESSIZE , $UPDATED = 0
	If Not FileExists ( $TEMP ) Then DirCreate ( $TEMP )
	Local $HDOWNLOAD = InetGet ( $URL , $FILE , 19 , 1 )
	TraySetState ( 1 )
	TraySetClick ( 8 )
	TraySetToolTip ( "MyBrowser" )
	TraySetOnEvent ( $TRAY_EVENT_PRIMARYDOWN , "TrayTipProgress" )
	Local $ICANCEL = TrayCreateItem ( LANG ( "AppUpdate" , "CancelUpdate" , "Cancel update" ) & " ..." )
	TrayItemSetOnEvent ( - 1 , "CancelAppUpdate" )
	$LANGDOWNLOADING = LANG ( "AppUpdate" , "Downloading" , "Downloading" )
	$LANGDOWNLOADTIPS = LANG ( "AppUpdate" , "DownloadTips" , "Click to view progress" )
	TrayTip ( "MyBrowser" , StringFormat ( "%s %s ...\n%s" , $LANGDOWNLOADING , "MyBrowser" , $LANGDOWNLOADTIPS ) , 10 , 1 )
	$CANCELAPPUPDATE = False
	Do
		Sleep ( 250 )
		If $CANCELAPPUPDATE Then
			$UPDATED = - 1
			_SETSTATUS ( "MyBrowser " & LANG ( "AppUpdate" , "UpdateCanceled" , "Update canceled" ) )
			ExitLoop
		EndIf
		$IBYTESSIZE = InetGetInfo ( $HDOWNLOAD , $INET_DOWNLOADREAD ) / 1024
		If IsHWnd ( $HSETTINGS ) Then
			_SETSTATUS ( StringFormat ( "%s %s ...  %.1fKB" , $LANGDOWNLOADING , "MyBrowser" , $IBYTESSIZE ) )
		EndIf
		If $TRAYTIPPROGRESS Or TRAYTIPEXISTS ( StringFormat ( "%s %s" , $LANGDOWNLOADING , "MyBrowser" ) ) Then
			TrayTip ( "MyBrowser" , StringFormat ( "%s %s ...  %.1fKB" , $LANGDOWNLOADING , "MyBrowser" , $IBYTESSIZE ) , 10 , 1 )
			$TRAYTIPPROGRESS = 0
		EndIf
	Until InetGetInfo ( $HDOWNLOAD , $INET_DOWNLOADCOMPLETE )
	InetClose ( $HDOWNLOAD )
	FileSetAttrib ( $FILE , "+A" )
	If Not $CANCELAPPUPDATE Then
		FileInstall ( "7z.exe" , $TEMP & "\7z.exe" , 1 )
		FileInstall ( "7z.dll" , $TEMP & "\7z.dll" , 1 )
		; J2: GitHub is slow or blocked in some networks. If update.txt names a mirror
		; and the primary download is unusable, fetch it from the mirror instead.
		If $MIRROR <> "" Then
			If RunWait ( $TEMP & "\7z.exe t """ & $FILE & """ -y" , $TEMP , @SW_HIDE ) <> 0 Then
				_LOG ( "self-update: primary download unusable, trying the mirror" )
				FileDelete ( $FILE )
				Local $HMIRROR = InetGet ( $MIRROR , $FILE , 19 , 1 )
				Do
					Sleep ( 250 )
				Until InetGetInfo ( $HMIRROR , $INET_DOWNLOADCOMPLETE )
				InetClose ( $HMIRROR )
			EndIf
		EndIf
		; A9: the manifest can carry the package hash. Verify it before unpacking; a
		; mismatch means the download is not what was published.
		If $SHA256 <> "" Then
			Local $SACTUALAPP = _SHA256FILE ( $FILE )
			If $SACTUALAPP <> "" And $SACTUALAPP <> StringLower ( $SHA256 ) Then
				_LOG ( "self-update hash mismatch: expected " & $SHA256 & ", got " & $SACTUALAPP )
				FileDelete ( $FILE )
				TrayItemDelete ( $ICANCEL )
				TraySetState ( 2 )
				DirRemove ( $TEMP , 1 )
				_ShowError ( StringFormat ( LANG ( "AppUpdate" , "HashMismatch" , "The downloaded update failed its checksum test. The update was cancelled." ) , "MyBrowser" ) , 64 )
				Return 0
			EndIf
		EndIf
		RunWait ( $TEMP & "\7z.exe x """ & $FILE & """ -y" , $TEMP , @SW_HIDE )
		If FileExists ( $TEMP & "\MyBrowser.exe" ) Then
			If FileExists ( $EXE ) Then
				FileMove ( $EXE , $EXE & ".bak" , 9 )
			EndIf
			If Not FileMove ( $TEMP & "\MyBrowser.exe" , $EXE , 9 ) Then
				; The old exe has already been moved aside. If the new one cannot take its
				; place the user is left with no launcher at all, so put the backup back.
				_LOG ( "self-update: could not place the new exe, restoring the backup" )
				If FileExists ( $EXE & ".bak" ) Then FileMove ( $EXE & ".bak" , $EXE , 9 )
				TrayItemDelete ( $ICANCEL )
				TraySetState ( 2 )
				DirRemove ( $TEMP , 1 )
				_ShowError ( LANG ( "AppUpdate" , "ReplaceFailed" , "Could not write the new version; the original program has been restored." ) )
				Return 0
			EndIf
			FileDelete ( $EXE & ".bak" )
			FileDelete ( $TEMP & "\7z.exe" )
			FileDelete ( $TEMP & "\7z.dll" )
			FileDelete ( $FILE )
			DirCopy ( $TEMP , @ScriptDir , 1 )
			$UPDATED = 1
		EndIf
	EndIf
	TrayItemDelete ( $ICANCEL )
	TraySetState ( 2 )
	$CANCELAPPUPDATE = False
	DirRemove ( $TEMP , 1 )
	Return $UPDATED
EndFunc
Func CANCELAPPUPDATE ( )
	$CANCELAPPUPDATE = True
EndFunc
Func SETTINGS ( )
	If StringInStr ( IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) , "Firefox" ) Then
		$DEFAULTPROFDIR = IniRead ( @AppDataDir & "\Mozilla\Firefox\profiles.ini" , "Profile0" , "Path" , "" )
		If $DEFAULTPROFDIR <> "" Then
			$DEFAULTPROFDIR = StringReplace ( $DEFAULTPROFDIR , "/" , "\" )
			$DEFAULTPROFDIR = @AppDataDir & "\Mozilla\Firefox\" & $DEFAULTPROFDIR
		EndIf
	EndIf
	SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
	Local $LANGINTVNEVER = LANG ( "GUI" , "IntvNever" , "Never" )
	Local $LANGINTVEVERYWEEK = LANG ( "GUI" , "IntvEveryWeek" , "Every week" )
	Local $LANGINTVEVERYDAY = LANG ( "GUI" , "IntvEveryDay" , "Every day" )
	Local $LANGINTVEVERYHOUR = LANG ( "GUI" , "IntvEveryHour" , "Every hour" )
	Local $LANGINTVONSTARTUP = LANG ( "GUI" , "IntvOnStartup" , "On startup" )
	Switch $UPDATEINTERVAL
	Case - 1
		$UPDATEINTERVAL = $LANGINTVNEVER
	Case 168
		$UPDATEINTERVAL = $LANGINTVEVERYWEEK
	Case 24
		$UPDATEINTERVAL = $LANGINTVEVERYDAY
	Case 1
		$UPDATEINTERVAL = $LANGINTVEVERYHOUR
Case Else
		$UPDATEINTERVAL = $LANGINTVONSTARTUP
	EndSwitch
	If FileExists ( $CHROMEDIR & "\chrome.dll" ) Then
		$CHROMEFILEVERSION = FileGetVersion ( $CHROMEDIR & "\chrome.dll" , "FileVersion" )
	ElseIf FileExists ( $CHROMEDIR & "\msedge.dll" ) Then
		$CHROMEFILEVERSION = FileGetVersion ( $CHROMEDIR & "\msedge.dll" , "FileVersion" )
	ElseIf FileExists ( $CHROMEDIR & "\firefox.exe" ) Then
		$CHROMEFILEVERSION = FileGetVersion ( $CHROMEDIR & "\firefox.exe" , "FileVersion" )
	ElseIf FileExists ( $CHROMEDIR & "\vivaldi.dll" ) Then
		$CHROMEFILEVERSION = FileGetVersion ( $CHROMEDIR & "\vivaldi.dll" , "FileVersion" )
	Else
	EndIf
	Opt ( "ExpandEnvStrings" , 0 )
	; E7: reopen where it was left. Negative coordinates are ignored, because a saved
	; position from a monitor that is no longer attached would put the window off-screen.
	Local $IWINX = Int ( IniRead ( $INIFILE , "Window" , "SettingsX" , "-1" ) )
	Local $IWINY = Int ( IniRead ( $INIFILE , "Window" , "SettingsY" , "-1" ) )
	If $IWINX < 0 Or $IWINY < 0 Then
		$IWINX = - 1
		$IWINY = - 1
	EndIf
	$HSETTINGS = GUICreate ( LANG ( "GUI" , "Title" , "MyBrowser" ) , 500 , 530 , $IWINX , $IWINY )
	; A single font and a flat light background, applied before any control is made.
	GUISetFont ( 9 , 400 , 0 , "Segoe UI" , $HSETTINGS )
	GUISetBkColor ( 0xFFFFFF , $HSETTINGS )
	GUISetOnEvent ( $GUI_EVENT_CLOSE , "ExitApp" )
	Local $LANGCOPYRIGHT = LANG ( "GUI" , "Copyright" , "MyBrowser %s" )
	$LANGCOPYRIGHT = StringFormat ( $LANGCOPYRIGHT , $APPVERSION )
	GUICtrlCreateLabel ( $LANGCOPYRIGHT , 210 , 10 , - 1 , - 1 )
	GUICtrlSetCursor ( - 1 , 0 )
	GUICtrlSetColor ( - 1 , 255 )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "About" , "About" ) )
	GUICtrlSetOnEvent ( - 1 , "OpenWebsite" )
	GUICtrlCreateLabel ( LANG ( "GUI" , "Instructions" , "Instructions" ) , 425 , 10 , - 1 , - 1 )
	GUICtrlSetCursor ( - 1 , 0 )
	GUICtrlSetColor ( - 1 , 255 )
	GUICtrlSetOnEvent ( - 1 , "Instructions" )
	GUICtrlCreateTab ( 5 , 35 , 492 , 430 )
	GUICtrlCreateTabItem ( LANG ( "GUI" , "TabGeneral" , "General" ) )
	GUICtrlCreateGroup ( LANG ( "GUI" , "GroupChromeApp" , "Browser executable" ) , 10 , 80 , 480 , 190 )
	; A semibold caption distinguishes each section without a heavy border.
	GUICtrlSetFont ( - 1 , 10 , 600 , 0 , "Segoe UI" )
	GUICtrlCreateLabel ( LANG ( "GUI" , "ChromePath" , "Browser path:" ) , 20 , 110 , - 1 , 20 )
	$HCHROMEPATH = GUICtrlCreateEdit ( $CHROMEPATH , 100 , 106 , 320 , 20 , $ES_AUTOHSCROLL )
	$HGETCHROMEPATH = GUICtrlCreateButton ( LANG ( "GUI" , "Browse" , "Browse" ) , 430 , 106 , 50 , 20 )
	GUICtrlSetOnEvent ( - 1 , "GUI_GetChromePath" )
	GUICtrlCreateLabel ( LANG ( "GUI" , "ChromeSource" , "Browser from:" ) , 20 , 144 , - 1 , 20 )
	$HCHROMESOURCE = GUICtrlCreateCombo ( "" , 100 , 140 , 160 , 20 , $CBS_DROPDOWNLIST )
	$LANGCHROMESOURCESYS = LANG ( "GUI" , "ChromeSourceSys" , "Your system" )
	$LANGCHROMESOURCEINSTALLER = LANG ( "GUI" , "ChromeSourceInstaller" , "Offline installer" )
	If StringInStr ( $PLATFORM , "win" ) Then
		If StringInStr ( $BROWSERTYPE , "Chrome" ) Or StringInStr ( $BROWSERTYPE , "Chromium" ) Then
			If $LANGUAGE = "en-US" Then
				GUICtrlSetData ( - 1 , $GUANFANG & "|" & $LANGCHROMESOURCESYS & "|" & $LANGCHROMESOURCEINSTALLER , "Official" )
			Else
				GUICtrlSetData ( - 1 , $GUANFANG & "|" & $LANGCHROMESOURCESYS & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
			EndIf
		ElseIf StringInStr ( $BROWSERTYPE , "Firefox" ) Or StringInStr ( $BROWSERTYPE , "Edge" ) Or StringInStr ( $BROWSERTYPE , "Vivaldi" ) Or StringInStr ( $BROWSERTYPE , "Brave" ) Or StringInStr ( $BROWSERTYPE , "Cent" ) Then
			If $LANGUAGE = "en-US" Then
				GUICtrlSetData ( - 1 , $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , "Official" )
			Else
				GUICtrlSetData ( - 1 , $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
			EndIf
		EndIf
	ElseIf StringInStr ( $PLATFORM , "mac" ) Or StringInStr ( $PLATFORM , "linux" ) Or StringInStr ( $PLATFORM , "android" ) Then
		If $LANGUAGE = "en-US" Then
			GUICtrlSetData ( - 1 , $GUANFANG , "Official" )
		Else
			GUICtrlSetData ( - 1 , $GUANFANG , $GUANFANG )
		EndIf
	EndIf
	GUICtrlSetOnEvent ( - 1 , "GUI_EventChromeSource" )
	GUICtrlCreateLabel ( LANG ( "GUI" , "Channel" , "Channel:" ) , 20 , 174 , - 1 , 20 )
	$HPLATFORM = GUICtrlCreateCombo ( "" , 70 , 170 , 70 , 20 , $CBS_DROPDOWNLIST )
	GUICtrlSetData ( - 1 , "win|mac|linux|android" , $PLATFORM )
	GUICtrlSetOnEvent ( - 1 , "GUI_CheckPlatform" )
	$HBROWSERTYPE = GUICtrlCreateCombo ( "" , 145 , 170 , 75 , 20 , $CBS_DROPDOWNLIST )
	GUICtrlSetData ( - 1 , "Chrome|Chromium|Edge|Brave|Firefox|Vivaldi|Cent|Supermium|Cromite" , $BROWSERTYPE )
	GUICtrlSetOnEvent ( - 1 , "GUI_CheckBrowserType" )
	$HCHANNEL = GUICtrlCreateCombo ( "" , 225 , 170 , 70 , 20 , $CBS_DROPDOWNLIST )
	GUICtrlSetData ( - 1 , "Stable|Beta|Dev|Canary" , $CHANNEL )
	GUICtrlSetOnEvent ( - 1 , "GUI_CheckChrome" )
	GUICtrlCreateButton ( LANG ( "GUI" , "CreateChromeShortcut" , "Create Shortcut" ) , 360 , 139 , 120 , 22 )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "CreateChromeShortcutTip" , "Create a shortcut of the current browser to the desktop(Does not support Chinese paths)" ) )
	GUICtrlSetOnEvent ( - 1 , "CreateChromeShortcut" )
	GUICtrlCreateLabel ( LANG ( "GUI" , "CheckBrowserWeishu" , "Browser digits:" ) , 20 , 204 , - 1 , 20 )
	$HX86 = GUICtrlCreateCombo ( "" , 130 , 200 , 130 , 20 , $CBS_DROPDOWNLIST )
	If $X86 = 1 Then
		$BROWSERBIT = "x86"
	ElseIf $X86 = 0 Then
		$BROWSERBIT = "x64"
	EndIf
	GUICtrlSetData ( - 1 , "x86|x64" , $BROWSERBIT )
	If StringInStr ( $BROWSERTYPE , "Vivaldi" ) Or StringInStr ( $BROWSERTYPE , "Cent" ) Then
		GUICtrlSetState ( - 1 , $GUI_DISABLE )
	EndIf
	GUICtrlSetOnEvent ( - 1 , "GUI_Eventx86" )
	GUICtrlCreateLabel ( LANG ( "GUI" , "CheckBrowserUpdate" , "Check update:" ) , 20 , 235 , 110 , 20 )
	$HUPDATEINTERVAL = GUICtrlCreateCombo ( "" , 130 , 230 , 130 , 20 , $CBS_DROPDOWNLIST )
	$VAR = StringFormat ( "%s|%s|%s|%s|%s" , $LANGINTVONSTARTUP , $LANGINTVEVERYHOUR , $LANGINTVEVERYDAY , $LANGINTVEVERYWEEK , $LANGINTVNEVER )
	GUICtrlSetData ( - 1 , $VAR , $UPDATEINTERVAL )
	$HCHECKUPDATE = GUICtrlCreateButton ( LANG ( "GUI" , "UpdateNow" , "Update Now" ) , 360 , 169 , 120 , 22 )
	GUICtrlSetOnEvent ( - 1 , "GUI_Start_End_ChromeUpdate" )
	GUICtrlCreateLabel ( LANG ( "GUI" , "LatestVersion" , "Latest Version:" ) , 280 , 204 , 100 , 20 )
	$HLATESTCHROMEVER = GUICtrlCreateLabel ( "" , 380 , 204 , 90 , 20 )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "ClickToViewUrl" , "Click to view urls" ) )
	GUICtrlSetCursor ( - 1 , 0 )
	GUICtrlSetColor ( - 1 , 255 )
	GUICtrlSetOnEvent ( - 1 , "GUI_ShowUrl" )
	GUICtrlCreateLabel ( LANG ( "GUI" , "CurrentVersion" , "Current version:" ) , 280 , 235 , 100 , 20 )
	$HCURRENTVER = GUICtrlCreateLabel ( "" , 380 , 235 , 90 , 20 )
	GUICtrlSetData ( - 1 , $CHROMEFILEVERSION )
	GUICtrlCreateGroup ( LANG ( "GUI" , "ChromeUserData" , "Browser User Data" ) , 10 , 290 , 480 , 80 )
	; A semibold caption distinguishes each section without a heavy border.
	GUICtrlSetFont ( - 1 , 10 , 600 , 0 , "Segoe UI" )
	GUICtrlCreateLabel ( LANG ( "GUI" , "UserDataDir" , "User Data folder:" ) , 20 , 320 , 110 , 20 )
	$HUSERDATADIR = GUICtrlCreateEdit ( $USERDATADIR , 130 , 315 , 290 , 20 , $ES_AUTOHSCROLL )
	GUICtrlCreateButton ( LANG ( "GUI" , "Browse" , "Browse" ) , 430 , 315 , 50 , 20 )
	GUICtrlSetOnEvent ( - 1 , "GUI_GetUserDataDir" )
	$HCOPYDATA = GUICtrlCreateCheckbox ( LANG ( "GUI" , "CopyDataFromeSys" , "Copy user data from your system" ) , 20 , 340 , - 1 , 20 )
	If Not $LANGFILE Then
	Else
	EndIf
	$HAPPUPDATE = GUICtrlCreateCheckbox ( LANG ( "GUI" , "NotifyMyBrowserUpdate" , "Let me know if a new version of MyBrowser is available" ) , 20 , 415 , - 1 , 20 )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "NotifyMyBrowserUpdateTips" , "Check for updates every 24 hours" ) )
	If $APPUPDATE = 1 Then
		GUICtrlSetState ( $HAPPUPDATE , $GUI_CHECKED )
	EndIf
	$HRUNINBACKGROUND = GUICtrlCreateCheckbox ( LANG ( "GUI" , "MyBrowserRunInBackground" , "Let MyBrowser run in the background until Browser exits" ) , 20 , 440 , - 1 , 20 )
	GUICtrlSetOnEvent ( - 1 , "GUI_RunInBackground" )
	If $RUNINBACKGROUND = 1 Then
		GUICtrlSetState ( $HRUNINBACKGROUND , $GUI_CHECKED )
	EndIf
	GUICtrlCreateTabItem ( LANG ( "GUI" , "TabAdvanced" , "Advanced" ) )
	GUICtrlCreateGroup ( LANG ( "GUI" , "ChromeCache" , "Browser cache" ) , 10 , 70 , 480 , 90 )
	GUICtrlCreateLabel ( LANG ( "GUI" , "PluginsDir" , "Plug-in directory (Firefox):" ) , 20 , 90 , 150 , 20 )
	$HPLUGINSDIR = GUICtrlCreateEdit ( $PLUGINSDIR , 130 , 85 , 290 , 20 , $ES_AUTOHSCROLL )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "PluginsDirTip" , "Browser plug-in directory" ) & @CRLF & LANG ( "GUI" , "DefaultDir" , "blank=default position" ) )
	$HGETPLUGINSDIR = GUICtrlCreateButton ( LANG ( "GUI" , "Browse" , "Browse" ) , 430 , 85 , 50 , 20 )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "PluginsDirToTip" , "Specify browser plug-in directory" ) )
	GUICtrlSetOnEvent ( - 1 , "GetPluginsDir" )
	GUICtrlCreateLabel ( LANG ( "GUI" , "CacheDir" , "Cache folder:" ) , 20 , 115 , 150 , 20 )
	$HCACHEDIR = GUICtrlCreateEdit ( $CACHEDIR , 130 , 110 , 290 , 20 , $ES_AUTOHSCROLL )
	Local $LANGCACHETIPS = LANG ( "GUI" , "ChromeCacheTips" , "Cache folder\nLeave empty to use default" )
	GUICtrlSetTip ( - 1 , StringFormat ( $LANGCACHETIPS , 0 ) )
	$HSELECTCACHEDIR = GUICtrlCreateButton ( LANG ( "GUI" , "Browse" , "Browse" ) , 430 , 110 , 50 , 20 )
	GUICtrlSetOnEvent ( - 1 , "GUI_SelectCacheDir" )
	GUICtrlCreateLabel ( LANG ( "GUI" , "CacheSize" , "Cache size:" ) , 20 , 140 , 150 , 20 )
	$HCACHESIZE = GUICtrlCreateEdit ( Round ( $CACHESIZE / 1024 / 1024 ) , 130 , 136 , 70 , 20 , $ES_AUTOHSCROLL )
	Local $LANGCACHESIZETIPS = LANG ( "GUI" , "ChromeCacheSizeTips" , "Cache size\n0 = Default" )
	GUICtrlSetTip ( - 1 , StringFormat ( $LANGCACHESIZETIPS , 0 ) )
	GUICtrlCreateLabel ( " MB" , 200 , 140 , 35 , 20 )
	$HCACHESIZESMART = GUICtrlCreateCheckbox ( LANG ( "GUI" , "AutoCacheSize" , "Automatically control cache size (Firefox)" ) , 230 , 135 , - 1 , 20 )
	If $CACHESIZESMART Then GUICtrlSetState ( - 1 , $GUI_CHECKED )
	GUICtrlCreateLabel ( LANG ( "GUI" , "CommandLine" , "Browser command line switches:" ) , 20 , 180 )
	Local $LPARAMS = StringReplace ( $PARAMS , " --" , Chr ( 13 ) & Chr ( 10 ) & "--" )
	$HPARAMS = GUICtrlCreateEdit ( $LPARAMS , 20 , 200 , 460 , 60 , BitOR ( $ES_WANTRETURN , $WS_VSCROLL , $ES_AUTOVSCROLL ) )
	Local $LANGCOMMANDLINETIPS = LANG ( "GUI" , "CommandLineTips" , "Browser command line switches\nEnvironment variables are supported,\nspecially %APP% represents the dir of MyBrowser." )
	GUICtrlSetTip ( - 1 , StringFormat ( $LANGCOMMANDLINETIPS , 0 ) )
	GUICtrlCreateGroup ( LANG ( "GUI" , "NetworkSettings" , "Network settings" ) , 10 , 280 , 480 , 115 )
	GUICtrlCreateLabel ( LANG ( "GUI" , "ThreadsNum" , "Download threads:" ) , 20 , 310 , 130 , 20 )
	$HDOWNLOADTHREADS = GUICtrlCreateInput ( $DOWNLOADTHREADS , 150 , 306 , 60 , 20 , $ES_NUMBER )
	Local $LANGTHREADSTIPS = LANG ( "GUI" , "ThreadsTips" , "Only apply to Chrome update" )
	GUICtrlSetTip ( - 1 , StringFormat ( $LANGTHREADSTIPS , 0 ) )
	GUICtrlSetOnEvent ( - 1 , "GUI_CheckThreadsNum" )
	GUICtrlCreateUpdown ( $HDOWNLOADTHREADS )
	GUICtrlSetLimit ( - 1 , 10 , 1 )
	GUICtrlCreateLabel ( LANG ( "GUI" , "ProxyType" , "Proxy type:" ) , 20 , 340 , 130 , 20 )
	$HPROXYTYPE = GUICtrlCreateCombo ( "" , 150 , 336 , 120 , 20 , $CBS_DROPDOWNLIST )
	GUICtrlSetOnEvent ( - 1 , "GUI_SetProxy" )
	Local $LANGPROXYDIRECT = LANG ( "GUI" , "ProxyDirect" , "No proxy" )
	Local $LANGPROXYIE = LANG ( "GUI" , "ProxyIE" , "System proxy" )
	If $PROXYTYPE = "DIRECT" Then
		$SPROXYTYPE = $LANGPROXYDIRECT
	ElseIf $PROXYTYPE = "SYSTEM" Then
		$SPROXYTYPE = $LANGPROXYIE
	Else
		$SPROXYTYPE = "HTTP"
	EndIf
	GUICtrlSetData ( - 1 , $LANGPROXYDIRECT & "|" & $LANGPROXYIE & "|HTTP" , $SPROXYTYPE )
	GUICtrlCreateLabel ( LANG ( "GUI" , "ProxyServer" , "Proxy sever:" ) , 20 , 370 , 130 , 20 )
	$HPROXYSEVER = GUICtrlCreateCombo ( "" , 150 , 366 , 120 , 20 )
	GUICtrlSetData ( - 1 , "127.0.0.1" )
	_GUICTRLCOMBOBOX_SETEDITTEXT ( $HPROXYSEVER , $PROXYSEVER )
	GUICtrlCreateLabel ( LANG ( "GUI" , "ProxyPort" , "Proxy port:" ) , 290 , 370 , 80 , 20 )
	$HPROXYPORT = GUICtrlCreateCombo ( "" , 370 , 366 , 80 , 20 )
	GUICtrlSetData ( - 1 , "1080|10808|4411" )
	_GUICTRLCOMBOBOX_SETEDITTEXT ( $HPROXYPORT , $PROXYPORT )
	GUI_SETPROXY ( )
	GUICtrlCreateGroup ( LANG ( "GUI" , "chromium" , "Chromium settings" ) , 10 , 405 , 480 , 45 )
	GUICtrlCreateButton ( LANG ( "GUI" , "setapion" , "Import GoogleAPI" ) , 20 , 422 , 140 , 22 )
	GUICtrlSetOnEvent ( - 1 , "GUI_setapion" )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "setapionTips" , "Import GoogleAPI key Chromium to login Google account" ) )
	GUICtrlCreateButton ( LANG ( "GUI" , "setapino" , "Clear GoogleAPI prompt" ) , 180 , 422 , 140 , 22 )
	GUICtrlSetOnEvent ( - 1 , "GUI_setapino" )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "setapinoTips" , "Do not import GoogleAPI key, only clear missing GoogleAPI key prompt" ) )
	GUICtrlCreateButton ( LANG ( "GUI" , "setapioff" , "Clear GoogleAPI" ) , 340 , 422 , 140 , 22 )
	GUICtrlSetOnEvent ( - 1 , "GUI_setapioff" )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "setapioffTips" , "Missing GoogleAPI key will prevent Chromium from logging into Google Account" ) )
	GUICtrlCreateTabItem ( LANG ( "GUI" , "FuZhu" , "Auxiliary" ) )
	GUICtrlCreateLabel ( LANG ( "GUI" , "StartWithChrome" , "Apps start with Browser:" ) , 20 , 80 , - 1 , 20 )
	$HEXAPPAUTOEXIT = GUICtrlCreateCheckbox ( LANG ( "GUI" , "QuitOnChromeExit" , "Quit on Browser exit*" ) , 240 , 75 , - 1 , 20 )
	If $EXAPPAUTOEXIT = 1 Then
		GUICtrlSetState ( $HEXAPPAUTOEXIT , $GUI_CHECKED )
	EndIf
	$HEXAPP = GUICtrlCreateEdit ( "" , 20 , 100 , 410 , 50 , BitOR ( $ES_WANTRETURN , $WS_VSCROLL , $ES_AUTOVSCROLL ) )
	If $EXAPP <> "" Then
		GUICtrlSetData ( - 1 , StringReplace ( $EXAPP , "||" , @CRLF ) & @CRLF )
	EndIf
	Local $LANGEXAPPSTIPS = LANG ( "GUI" , "ExAppsTips" , "Apps start with Browser\nBatch files, vbs files are also supported." )
	GUICtrlSetTip ( - 1 , StringFormat ( $LANGEXAPPSTIPS , 0 ) )
	GUICtrlCreateButton ( LANG ( "GUI" , "AddApp" , "Add" ) , 440 , 100 , 40 , 20 )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "AddAppTips" , "Add external app" ) )
	GUICtrlSetOnEvent ( - 1 , "GUI_AddExApp" )
	GUICtrlCreateLabel ( LANG ( "GUI" , "RunOnChromeExit" , "Apps run on Browser exit*:" ) , 20 , 170 , - 1 , 20 )
	$HEXAPP2 = GUICtrlCreateEdit ( "" , 20 , 190 , 410 , 50 , BitOR ( $ES_WANTRETURN , $WS_VSCROLL , $ES_AUTOVSCROLL ) )
	If $EXAPP2 <> "" Then
		GUICtrlSetData ( - 1 , StringReplace ( $EXAPP2 , "||" , @CRLF ) & @CRLF )
	EndIf
	Local $LANGEXAPPS2TIPS = LANG ( "GUI" , "ExApps2Tips" , "Apps run on Browser exit\nBatch files, vbs files are also supported." )
	GUICtrlSetTip ( - 1 , StringFormat ( $LANGEXAPPS2TIPS , 0 ) )
	GUICtrlCreateButton ( LANG ( "GUI" , "AddApp" , "Add" ) , 440 , 190 , 40 , 20 )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "AddAppTips" , "Add external app" ) )
	GUICtrlSetOnEvent ( - 1 , "GUI_AddExApp2" )
	GUICtrlCreateGroup ( LANG ( "GUI" , "Bosskey" , "Boss key*" ) , 10 , 250 , 480 , 90 )
	GUICtrlCreateLabel ( LANG ( "GUI" , "Hotkey" , "Keyboard:" ) , 20 , 280 , 110 , 20 )
	$HBOSSKEY = GUICtrlCreateInput ( "" , 130 , 276 , 140 , 20 )
	Local $KEY = StringRegExpReplace ( $BOSSKEY , "[!+#^]+" , "" )
	Local $KEY1
	If $KEY Then
		If StringInStr ( $BOSSKEY , "+" ) Then
			$KEY1 &= " + Shift"
		EndIf
		If StringInStr ( $BOSSKEY , "^" ) Then
			$KEY1 &= " + Ctrl"
		EndIf
		If StringInStr ( $BOSSKEY , "!" ) Then
			$KEY1 &= " + Alt"
		EndIf
		If StringInStr ( $BOSSKEY , "#" ) Then
			$KEY1 &= " + Win"
		EndIf
		If Not $KEY1 Then
			$KEY1 = "Ctrl"
		Else
			$KEY1 = StringTrimLeft ( $KEY1 , 3 )
		EndIf
		$KEY = $KEY1 & " + " & $KEY
		GUICtrlSetData ( $HBOSSKEY , $KEY )
	EndIf
	Local $MBUTTON = LANG ( "GUI" , "MiddleButton" , "Middle button" )
	Local $RBUTTON = LANG ( "GUI" , "RightButton" , "Right button" )
	Local $DBCLICK = LANG ( "GUI" , "DoubleClick" , "Double click" )
	Local $DRAGDROP = LANG ( "GUI" , "DragDrop" , "Drag & drop" )
	$HBOSSKEYM = GUICtrlCreateCheckbox ( LANG ( "GUI" , "MouseClick" , "Mouse:" ) , 20 , 306 , 110 , 20 )
	GUICtrlSetOnEvent ( - 1 , "Gui_EventMouseClick" )
	$HBOSSKEYM1 = GUICtrlCreateCombo ( "" , 130 , 306 , 140 , 20 , $CBS_DROPDOWNLIST )
	$HBOSSKEYM2 = GUICtrlCreateCombo ( "" , 290 , 306 , 140 , 20 , $CBS_DROPDOWNLIST )
	Local $BUTTON , $ACT
	If $BOSSKEYM = $AU3_MDCLICK Or $BOSSKEYM = $AU3_MDROP Then
		$BUTTON = $MBUTTON
	Else
		$BUTTON = $RBUTTON
	EndIf
	If $BOSSKEYM = $AU3_RDROP Or $BOSSKEYM = $AU3_MDROP Then
		$ACT = $DRAGDROP
	Else
		$ACT = $DBCLICK
	EndIf
	GUICtrlSetData ( $HBOSSKEYM1 , $MBUTTON & "|" & $RBUTTON , $BUTTON )
	GUICtrlSetData ( $HBOSSKEYM2 , $DBCLICK & "|" & $DRAGDROP , $ACT )
	If $BOSSKEYM Then
		GUICtrlSetState ( $HBOSSKEYM , $GUI_CHECKED )
	Else
		GUICtrlSetState ( $HBOSSKEYM1 , $GUI_DISABLE )
		GUICtrlSetState ( $HBOSSKEYM2 , $GUI_DISABLE )
	EndIf
	$DICKEYS = CREATEKEYSDIC ( )
	$HFUNCHOTKEY = DllCallbackRegister ( "GUI_EventHotkey" , "lresult" , "hwnd;uint;wparam;lparam" )
	$HWNDPROC = _WINAPI_SETWINDOWLONG ( GUICtrlGetHandle ( $HBOSSKEY ) , $GWL_WNDPROC , DllCallbackGetPtr ( $HFUNCHOTKEY ) )
	$HHIDE2TRAY = GUICtrlCreateCheckbox ( LANG ( "GUI" , "Hide2Tray" , "Hide to system tray" ) , 290 , 276 , - 1 , 20 )
	If $HIDE2TRAY Then
		GUICtrlSetState ( $HHIDE2TRAY , $GUI_CHECKED )
	EndIf
	GUICtrlCreateGroup ( LANG ( "GUI" , "Tab" , "Tab*" ) , 10 , 346 , 480 , 110 )
	$HHOOKBOX = GUICtrlCreateCheckbox ( LANG ( "GUI" , "HookBox" , "Enable Hook" ) , 20 , 366 , - 1 , 20 )
	GUICtrlSetOnEvent ( - 1 , "Gui_HookBox" )
	GUICtrlSetTip ( - 1 , StringFormat ( LANG ( "GUI" , "HookBoxTip" , "1.hook.dll can implement ""Double click to close the tab"", ""Right-click to close the tab"", ""Mouse wheel switch tab"", ""Keep the last tab"" and ""boss key"", the first four functions are 72 Chrome browsers of versions above are not valid \n2. The settings of ""Double click to close the tab"", ""Right-click to close the tab"", and ""Scroll wheel switch tab"" are effective for both TabPlus and Hook" ) ) )
	$HTABPLUS = GUICtrlCreateCheckbox ( LANG ( "GUI" , "TabPlus" , "Enable TabPlus" ) , 240 , 366 , - 1 , 20 )
	GUICtrlSetOnEvent ( - 1 , "Gui_TabPlus" )
	GUICtrlSetTip ( - 1 , StringFormat ( LANG ( "GUI" , "TabPlusTip" , "1.TabPlus can implement the functions of ""Double click to close the tab"", ""Right-click to close the tab"", ""Scroll wheel to switch the tab"" \n2. ""Double click to close the tab"", ""Right-click to close the tab"", ""Scroll wheel to switch the tab"" Settings take effect for both TabPlus and Hook" ) ) )
	$HDOUBLECLICK2CLOSETAB = GUICtrlCreateCheckbox ( LANG ( "GUI" , "DoubleClick2CloseTab" , "Double click to close tab" ) , 20 , 396 , - 1 , 20 )
	GUICtrlSetTip ( - 1 , StringFormat ( LANG ( "GUI" , "DoubleClick2CloseTabTips" , "Conflicts with WGesture, StrokesPlus, etc." ) ) )
	$HRIGHTCLICK2CLOSETAB = GUICtrlCreateCheckbox ( LANG ( "GUI" , "RightClick2CloseTab" , "Right click to close tab" ) , 20 , 426 , - 1 , 20 )
	GUICtrlSetTip ( - 1 , StringFormat ( LANG ( "GUI" , "RightClick2CloseTabTips" , "1.Shift + right to display the right-click menu \n 2.Conflicts with Mouseinc, WGesture, etc." ) ) )
	$HMOUSE2SWITCHTAB = GUICtrlCreateCheckbox ( LANG ( "GUI" , "Mouse2SwitchTab" , "Mouse wheel to switch tabs" ) , 240 , 396 , - 1 , 20 )
	$HKEEPLASTTAB = GUICtrlCreateCheckbox ( LANG ( "GUI" , "KeepLastTab" , "Keep last tab" ) , 240 , 426 , - 1 , 20 )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "KeepLastTabTips" , "Not valid for Chromium core 72 and above" ) )
	If StringInStr ( $MOUSECLICK2CLOSETAB , $AU3_LDCLICK ) Then
		GUICtrlSetState ( $HDOUBLECLICK2CLOSETAB , $GUI_CHECKED )
	EndIf
	If StringInStr ( $MOUSECLICK2CLOSETAB , $AU3_RCLICK ) Then
		GUICtrlSetState ( $HRIGHTCLICK2CLOSETAB , $GUI_CHECKED )
	EndIf
	If StringInStr ( $MOUSE2SWITCHTAB , $AU3_WHEELDOWN ) Then
		GUICtrlSetState ( $HMOUSE2SWITCHTAB , $GUI_CHECKED )
	EndIf
	If $KEEPLASTTAB = 1 Then
		GUICtrlSetState ( $HKEEPLASTTAB , $GUI_CHECKED )
	Else
		GUICtrlSetState ( $HKEEPLASTTAB , $GUI_UNCHECKED )
	EndIf
	If $TABPLUS = 1 Then
		GUICtrlSetState ( $HTABPLUS , $GUI_CHECKED )
	Else
		GUICtrlSetState ( $HTABPLUS , $GUI_UNCHECKED )
	EndIf
	If $HOOKBOX = 1 Then
		GUICtrlSetState ( $HHOOKBOX , $GUI_CHECKED )
	Else
		GUICtrlSetState ( $HKEEPLASTTAB , $GUI_DISABLE )
		GUICtrlSetState ( $HBOSSKEYM , $GUI_DISABLE )
		GUICtrlSetState ( $HBOSSKEYM1 , $GUI_DISABLE )
		GUICtrlSetState ( $HBOSSKEYM2 , $GUI_DISABLE )
	EndIf
	If $TABPLUS = 0 And $HOOKBOX = 0 Then
		GUICtrlSetState ( $HDOUBLECLICK2CLOSETAB , $GUI_DISABLE )
		GUICtrlSetState ( $HRIGHTCLICK2CLOSETAB , $GUI_DISABLE )
		GUICtrlSetState ( $HMOUSE2SWITCHTAB , $GUI_DISABLE )
		GUICtrlSetState ( $HKEEPLASTTAB , $GUI_DISABLE )
	EndIf
	If GUICtrlRead ( $HDOUBLECLICK2CLOSETAB ) = $GUI_CHECKED Then $MOUSECLICK2CLOSETAB2 = "Check"
	If GUICtrlRead ( $HDOUBLECLICK2CLOSETAB ) = $GUI_UNCHECKED Then $MOUSECLICK2CLOSETAB2 = "unCheck"
	If GUICtrlRead ( $HRIGHTCLICK2CLOSETAB ) = $GUI_CHECKED Then $RIGHTCLICK2CLOSETAB2 = "Check"
	If GUICtrlRead ( $HRIGHTCLICK2CLOSETAB ) = $GUI_UNCHECKED Then $RIGHTCLICK2CLOSETAB2 = "unCheck"
	If GUICtrlRead ( $HMOUSE2SWITCHTAB ) = $GUI_CHECKED Then $MOUSE2SWITCHTAB2 = "Check"
	If GUICtrlRead ( $HMOUSE2SWITCHTAB ) = $GUI_UNCHECKED Then $MOUSE2SWITCHTAB2 = "unCheck"
	GUICtrlCreateTabItem ( LANG ( "GUI" , "kuozhan" , "Extension" ) )
	GUICtrlCreateGroup ( LANG ( "GUI" , "MouseInc" , "MouseInc mouse gesture" ) , 10 , 130 , 480 , 50 )
	$AMOUSEINC = GUICtrlCreateCheckbox ( LANG ( "GUI" , "MouseIncA" , "MouseInc mouse gesture" ) , 50 , 150 , - 1 , 20 )
	GUICtrlSetOnEvent ( - 1 , "Gui_EventMouseInc" )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "MouseIncATips" , "conflicts with [right-click to close tab] but does not affect usage" ) )
	$BMOUSEINC = GUICtrlCreateCheckbox ( LANG ( "GUI" , "MouseIncB" , "MouseInc closes with browser" ) , 300 , 150 , - 1 , 20 )
	GUICtrlSetOnEvent ( - 1 , "Gui_EventMouseInc" )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "MouseIncBTips" , "Browser restart or MyBrowser is required to take effect" ) )
	If $MOUSEINCA = 1 Then
		GUICtrlSetState ( $AMOUSEINC , $GUI_CHECKED )
		If $MOUSEINCB = 1 Then
			GUICtrlSetState ( $BMOUSEINC , $GUI_CHECKED )
		Else
			GUICtrlSetState ( $BMOUSEINC , $GUI_UNCHECKED )
		EndIf
	Else
		GUICtrlSetState ( $AMOUSEINC , $GUI_UNCHECKED )
		GUICtrlSetState ( $BMOUSEINC , $GUI_DISABLE )
	EndIf
	GUICtrlCreateGroup ( LANG ( "GUI" , "GreenChrome" , "GreenChrome settings" ) , 10 , 70 , 480 , 50 )
	$SETGC = GUICtrlCreateButton ( LANG ( "GUI" , "setgcon" , "Inject GreenChrome" ) , 20 , 90 , 140 , 20 )
	GUICtrlSetOnEvent ( - 1 , "GUI_setgc" )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "setgconTips" , "Release and inject GreenChrome" ) )
	$GCSETTING = GUICtrlCreateButton ( LANG ( "GUI" , "gcsetting" , "Config GreenChrome" ) , 180 , 90 , 140 , 20 )
	GUICtrlSetOnEvent ( - 1 , "GUI_gcsetting" )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "gcsettingTips" , "Open GreenChrome profile" ) )
	$GCAUTOSET = GUICtrlCreateCheckbox ( LANG ( "GUI" , "AutoSet" , "Automatic inject" ) , 340 , 90 , 140 , 20 )
	GUICtrlSetOnEvent ( - 1 , "GUI_GCAutoSet" )
	GUICtrlSetTip ( - 1 , LANG ( "GUI" , "AutoSetTips" , "Automatically injected after browser update" ) )
	If $GREENCHROME = 1 Then
		GUICtrlSetData ( $SETGC , LANG ( "GUI" , "setgcoff" , "Detach GreenChrome" ) )
		GUICtrlSetTip ( $SETGC , LANG ( "GUI" , "setgcoffTips" , "Detach and delete GreenChrome" ) )
		GUICtrlSetState ( $SETCPP , $GUI_DISABLE )
	Else
		GUICtrlSetState ( $GCSETTING , $GUI_DISABLE )
	EndIf
	If $GREENCHROMEAUTO = 1 Then
		GUICtrlSetState ( $GCAUTOSET , $GUI_CHECKED )
	EndIf
	If $CHROMEPLUSPLUS = 1 Then
		GUICtrlSetData ( $SETCPP , LANG ( "GUI" , "setcppoff" , "Detach Chrome++" ) )
		GUICtrlSetTip ( $SETCPP , LANG ( "GUI" , "setcppoffTips" , "Detach and delete Chrome++" ) )
		GUICtrlSetState ( $SETGC , $GUI_DISABLE )
	Else
		GUICtrlSetState ( $CPPSETTINGTIPS , $GUI_DISABLE )
	EndIf
	If $CHROMEPLUSPLUSAUTO = 1 Then
		GUICtrlSetState ( $CPPAUTOSET , $GUI_CHECKED )
		GUICtrlSetState ( $GCAUTOSET , $GUI_DISABLE )
	EndIf
	GUICtrlCreateTabItem ( "" )
	$HPROGRESS1 = GUICtrlCreateProgress ( 0 , 504 , 500 , 5 )
	$HSETTINGSOK = GUICtrlCreateButton ( LANG ( "GUI" , "OK" , "OK" ) , 260 , 471 , 70 , 25 )
	GUICtrlSetOnEvent ( - 1 , "GUI_SettingsOK" )
	If ( ( StringInStr ( $BROWSERTYPE , "Firefox" ) And Not FileExists ( $CHROMEDIR & "\firefox.exe" ) ) Or ( StringInStr ( $BROWSERTYPE , "Vivaldi" ) And Not FileExists ( $CHROMEDIR & "\vivaldi.exe" ) ) Or ( StringInStr ( $BROWSERTYPE , "Cent" ) And Not FileExists ( $CHROMEDIR & "\chrome.exe" ) ) ) Then
		GUICtrlSetState ( - 1 , $GUI_DISABLE )
	Else
		GUICtrlSetState ( - 1 , $GUI_FOCUS )
	EndIf
	GUICtrlCreateButton ( LANG ( "GUI" , "Cancel" , "Cancel" ) , 340 , 471 , 70 , 25 )
	GUICtrlSetOnEvent ( - 1 , "ExitApp" )
	$HSETTINGSAPPLY = GUICtrlCreateButton ( LANG ( "GUI" , "Apply" , "Apply" ) , 420 , 471 , 70 , 25 )
	GUICtrlSetOnEvent ( - 1 , "GUI_SettingsApply" )
	; A visible way in to the About window. Clicking the version label worked, but nobody
	; finds a link that does not look like one.
	Local $HABOUTBTN = GUICtrlCreateButton ( LANG ( "GUI" , "About" , "About" ) , 20 , 471 , 70 , 25 )
	GUICtrlSetOnEvent ( - 1 , "OPENWEBSITE" )
	$LANGSETTINGSTIPS = StringFormat ( LANG ( "GUI" , "SettingsTips" , "Double click ""%s.vbs"" will show this window again" ) , $APPNAME )
	$HSTAUSBAR = _GUICTRLSTATUSBAR_CREATE ( $HSETTINGS , - 1 , $LANGSETTINGSTIPS )
	Opt ( "ExpandEnvStrings" , 1 )
	FileChangeDir ( @ScriptDir )
	If StringInStr ( IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) , "Firefox" ) Then
		If FileExists ( $DEFAULTPROFDIR ) Then
			GUICtrlSetState ( $HCOPYDATA , $GUI_ENABLE )
			If $FIRSTRUN And Not FileExists ( $USERDATADIR & "\prefs.js" ) Then GUICtrlSetState ( $HCOPYDATA , $GUI_CHECKED )
		Else
			GUICtrlSetState ( $HCOPYDATA , $GUI_DISABLE )
		EndIf
	Else
		If Not FileExists ( FULLPATH ( $USERDATADIR ) & "\Local State" ) And FileExists ( $DEFAULTUSERDATADIR & "\Local State" ) Then
			GUICtrlSetState ( $HCOPYDATA , $GUI_CHECKED )
		EndIf
	EndIf
	GUISetState ( @SW_SHOW )
	If $PLATFORM = "mac" Then
		GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Firefox" , $BROWSERTYPE )
		If $BROWSERTYPE = "Chrome" Then
			GUICtrlSetData ( $HCHANNEL , "|Stable|Beta|Dev|Canary" , $CHANNEL )
		ElseIf $BROWSERTYPE = "Chromium" Or $BROWSERTYPE = "Firefox" Then
			GUICtrlSetData ( $HCHANNEL , "" )
			GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		EndIf
		GUICtrlSetState ( $HX86 , $GUI_DISABLE )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_DISABLE )
	ElseIf $PLATFORM = "linux" Then
		GUICtrlSetData ( $HBROWSERTYPE , "|Chromium|Firefox" , $BROWSERTYPE )
		If $BROWSERTYPE = "Chromium" Or $BROWSERTYPE = "Firefox" Then
			GUICtrlSetData ( $HCHANNEL , "" )
			GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		EndIf
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_DISABLE )
	ElseIf $PLATFORM = "android" Then
		GUICtrlSetData ( $HBROWSERTYPE , "|Chromium" , $BROWSERTYPE )
		GUICtrlSetState ( $HX86 , $GUI_DISABLE )
		GUICtrlSetData ( $HCHANNEL , "" )
		GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_DISABLE )
	ElseIf $PLATFORM = "win" Then
		If $BROWSERTYPE = "Chromium" Or $BROWSERTYPE = "Vivaldi" Or $BROWSERTYPE = "Cent" Then
			GUICtrlSetData ( $HCHANNEL , "" )
			GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		ElseIf $BROWSERTYPE = "Brave" Then
			GUICtrlSetData ( $HCHANNEL , "|Release|Beta|Dev|Nightly" , $CHANNEL )
		ElseIf $BROWSERTYPE = "Firefox" Then
			GUICtrlSetData ( $HCHANNEL , "|Release|ESR|Beta|Dev|Nightly" , $CHANNEL )
		EndIf
	EndIf
	AdlibRegister ( "GUI_ShowLatestChromeVer" , 1000 )
	While Not $SETTINGSOK
		Sleep ( 100 )
	WEnd
	Local $AWINPOS = WinGetPos ( $HSETTINGS )
	If IsArray ( $AWINPOS ) Then
		IniWrite ( $INIFILE , "Window" , "SettingsX" , $AWINPOS [ 0 ] )
		IniWrite ( $INIFILE , "Window" , "SettingsY" , $AWINPOS [ 1 ] )
	EndIf
	GUIDelete ( $HSETTINGS )
	DllCallbackFree ( $HFUNCHOTKEY )
	$DICKEYS = ""
	$HSETTINGS = ""
EndFunc
Func GUI_EVENTMOUSECLICK ( )
	If GUICtrlRead ( $HBOSSKEYM ) = $GUI_CHECKED Then
		GUICtrlSetState ( $HBOSSKEYM1 , $GUI_ENABLE )
		GUICtrlSetState ( $HBOSSKEYM2 , $GUI_ENABLE )
	Else
		GUICtrlSetState ( $HBOSSKEYM1 , $GUI_DISABLE )
		GUICtrlSetState ( $HBOSSKEYM2 , $GUI_DISABLE )
	EndIf
EndFunc
Func GUI_EVENTMOUSEINC ( )
	If GUICtrlRead ( $AMOUSEINC ) = $GUI_CHECKED Then
		GUICtrlSetState ( $BMOUSEINC , $GUI_ENABLE )
		$MOUSEINCA = IniWrite ( $INIFILE , "Settings" , "MouseIncA" , 1 )
	Else
		GUICtrlSetState ( $BMOUSEINC , $GUI_DISABLE )
		$MOUSEINCA = IniWrite ( $INIFILE , "Settings" , "MouseIncA" , 0 )
	EndIf
	If GUICtrlRead ( $BMOUSEINC ) = $GUI_CHECKED Then
		$MOUSEINCB = IniWrite ( $INIFILE , "Settings" , "MouseIncB" , 1 )
	Else
		$MOUSEINCB = IniWrite ( $INIFILE , "Settings" , "MouseIncB" , 0 )
	EndIf
EndFunc
Func GUI_HOOKBOX ( )
	If GUICtrlRead ( $HHOOKBOX ) = $GUI_CHECKED Then
		GUICtrlSetState ( $HKEEPLASTTAB , $GUI_ENABLE )
		GUICtrlSetState ( $HBOSSKEYM , $GUI_ENABLE )
		GUICtrlSetState ( $HBOSSKEYM1 , $GUI_ENABLE )
		GUICtrlSetState ( $HBOSSKEYM2 , $GUI_ENABLE )
		GUICtrlSetState ( $HDOUBLECLICK2CLOSETAB , $GUI_ENABLE )
		GUICtrlSetState ( $HRIGHTCLICK2CLOSETAB , $GUI_ENABLE )
		GUICtrlSetState ( $HMOUSE2SWITCHTAB , $GUI_ENABLE )
		Return
	EndIf
	$LANGHOOKBOX = LANG ( "GUI" , "HookBoxTips" , "Description: \n\n1. Hook.dll can implement ""Double click to close tab"", ""Right-click to close tab"", ""Mouse wheel switch tab"", ""Keep last tab"" and ""boss key"" functions, the first four Features are not valid for Chrome core browsers 72 and above; \n2. The settings of ""Double click to close the tab"", ""Right-click to close the tab"", and ""Scroll wheel to switch tabs"" are effective for both TabPlus and Hook. \n\nAre you sure you want to cancel this option?" )
	$MSG = MsgBox ( 36 + 256 , "MyBrowser" , StringFormat ( $LANGHOOKBOX , 0 ) , 0 , $HSETTINGS )
	If $MSG = 6 Then
		GUICtrlSetState ( $HKEEPLASTTAB , $GUI_DISABLE )
		GUICtrlSetState ( $HBOSSKEYM , $GUI_DISABLE )
		GUICtrlSetState ( $HBOSSKEYM1 , $GUI_DISABLE )
		GUICtrlSetState ( $HBOSSKEYM2 , $GUI_DISABLE )
		If GUICtrlRead ( $HTABPLUS ) = $GUI_UNCHECKED Then
			GUICtrlSetState ( $HDOUBLECLICK2CLOSETAB , $GUI_DISABLE )
			GUICtrlSetState ( $HRIGHTCLICK2CLOSETAB , $GUI_DISABLE )
			GUICtrlSetState ( $HMOUSE2SWITCHTAB , $GUI_DISABLE )
		EndIf
	Else
		GUICtrlSetState ( $HHOOKBOX , $GUI_CHECKED )
	EndIf
EndFunc
Func GUI_TABPLUS ( )
	If GUICtrlRead ( $HTABPLUS ) = $GUI_CHECKED Then
		GUICtrlSetState ( $HDOUBLECLICK2CLOSETAB , $GUI_ENABLE )
		GUICtrlSetState ( $HRIGHTCLICK2CLOSETAB , $GUI_ENABLE )
		GUICtrlSetState ( $HMOUSE2SWITCHTAB , $GUI_ENABLE )
		Return
	EndIf
	$LANGTABPLUS = LANG ( "GUI" , "TabPlusTips" , "Note: \n\n1. TabPlus can implement the functions of ""Double click to close the tab"", ""Right-click to close the tab"", ""Scroll wheel switch tab""; \n2. The setting of ""Scroll Wheel Switch Tab"" is effective for both TabPlus and Hook. \n\nAre you sure you want to cancel this option?" )
	$MSG = MsgBox ( 36 + 256 , "MyBrowser" , StringFormat ( $LANGTABPLUS , 0 ) , 0 , $HSETTINGS )
	If $MSG = 6 Then
		If GUICtrlRead ( $HHOOKBOX ) = $GUI_UNCHECKED Then
			GUICtrlSetState ( $HDOUBLECLICK2CLOSETAB , $GUI_DISABLE )
			GUICtrlSetState ( $HRIGHTCLICK2CLOSETAB , $GUI_DISABLE )
			GUICtrlSetState ( $HMOUSE2SWITCHTAB , $GUI_DISABLE )
		EndIf
	Else
		GUICtrlSetState ( $HTABPLUS , $GUI_CHECKED )
	EndIf
EndFunc
Func GUI_SETGC ( )
	$CHROMEPATH = $CHROMEDIR & "\" & $CHROMEEXE
	If FileExists ( $CHROMEPATH ) Then
		$GREENCHROMEDLL = $CHROMEDIR & "\GreenChrome.dll"
		$GREENCHROMEINI = $CHROMEDIR & "\GreenChrome.ini"
		$SETDLL = $CHROMEDIR & "\setdll.exe"
		If GUICtrlRead ( $SETGC ) = StringFormat ( LANG ( "GUI" , "setgcon" , "Inject GreenChrome" ) ) Then
			If _WINAPI_GETBINARYTYPE ( $CHROMEPATH ) Then
				Switch @extended
				Case $SCS_32BIT_BINARY
					If FileExists ( $GREENCHROMEDLL ) Then FileDelete ( $GREENCHROMEDLL )
					FileInstall ( "GreenChrome.dll" , $GREENCHROMEDLL , 1 )
					If Not FileExists ( $SETDLL ) Then FileInstall ( "setdll.exe" , $SETDLL , 1 )
				Case $SCS_64BIT_BINARY
					If FileExists ( $GREENCHROMEDLL ) Then FileDelete ( $GREENCHROMEDLL )
					FileInstall ( "GreenChrome64.dll" , $GREENCHROMEDLL , 1 )
					If Not FileExists ( $SETDLL ) Then FileInstall ( "setdll64.exe" , $SETDLL , 1 )
			Case Else
					MsgBox ( 64 , "MyBrowser" , """" & $CHROMEPATH & """" & $WUXIAOAPP & $PLEASECHECK , 0 , $HSETTINGS )
					Return
				EndSwitch
			Else
				MsgBox ( 64 , "MyBrowser" , """" & $CHROMEPATH & """" & $WUXIAOAPP & $PLEASECHECK , 0 , $HSETTINGS )
				Return
			EndIf
			If Not FileExists ( $GREENCHROMEINI ) Then FileInstall ( "GreenChrome.ini" , $GREENCHROMEINI , 1 )
			$CMD = "cd /d """ & $CHROMEDIR & """ && setdll /d:GreenChrome.dll " & $CHROMEEXE
			Run ( @ComSpec & " /c " & $CMD , "" , @SW_HIDE )
			Sleep ( 1000 )
			If FileExists ( $CHROMEDIR & "\" & $CHROMEEXE & "~" ) Then
				If ProcessExists ( """" & $CHROMEEXE & """" ) Then
					MsgBox ( 0 , "MyBrowser" , $INJECTGC1 , 0 , $HSETTINGS )
				Else
					MsgBox ( 0 , "MyBrowser" , $INJECTGC2 , 0 , $HSETTINGS )
				EndIf
				FileDelete ( $CHROMEDIR & "\" & $CHROMEEXE & "~" )
				IniWrite ( $INIFILE , "Settings" , "GreenChrome" , 1 )
				GUICtrlSetData ( $SETGC , LANG ( "GUI" , "setgcoff" , "Detach GreenChrome" ) )
				GUICtrlSetTip ( $SETGC , LANG ( "GUI" , "setgcoffTips" , "Detach and delete GreenChrome" ) )
				GUICtrlSetState ( $GCSETTING , $GUI_ENABLE )
				GUICtrlSetState ( $SETCPP , $GUI_DISABLE )
				GUICtrlSetState ( $CPPAUTOSET , $GUI_UNCHECKED )
				If GUICtrlRead ( $GCAUTOSET ) = $GUI_CHECKED Then
					GUICtrlSetState ( $CPPAUTOSET , $GUI_DISABLE )
				EndIf
			EndIf
			If FileExists ( $CHROMEDIR & "\" & $CHROMEEXE & "#" ) Then
				If Not ProcessExists ( """" & $CHROMEEXE & """" ) Then FileDelete ( $CHROMEDIR & "\" & $CHROMEEXE & "#" )
				FileDelete ( $GREENCHROMEDLL )
				FileDelete ( $GREENCHROMEINI )
				MsgBox ( 64 , "MyBrowser" , $INJECTGC3 , 0 , $HSETTINGS )
			EndIf
			FileDelete ( $SETDLL )
		ElseIf GUICtrlRead ( $SETGC ) = StringFormat ( LANG ( "GUI" , "setgcoff" , "Detach GreenChrome" ) ) Then
			If _WINAPI_GETBINARYTYPE ( $CHROMEPATH ) Then
				Switch @extended
				Case $SCS_32BIT_BINARY
					If Not FileExists ( $SETDLL ) Then FileInstall ( "setdll.exe" , $SETDLL , 1 )
				Case $SCS_64BIT_BINARY
					If Not FileExists ( $SETDLL ) Then FileInstall ( "setdll64.exe" , $SETDLL , 1 )
			Case Else
					MsgBox ( 64 , "MyBrowser" , """" & $CHROMEPATH & """" & $WUXIAOAPP & $PLEASECHECK , 0 , $HSETTINGS )
					Return
				EndSwitch
			Else
				MsgBox ( 64 , "MyBrowser" , """" & $CHROMEPATH & """" & $WUXIAOAPP & $PLEASECHECK , 0 , $HSETTINGS )
				Return
			EndIf
			If Not FileExists ( $GREENCHROMEDLL ) Then
				MsgBox ( 64 , "MyBrowser" , $NOTFOUND & """" & $GREENCHROMEDLL & """" & $PLEASECHECK , 0 , $HSETTINGS )
				Return
			EndIf
			$CMD = "cd /d """ & $CHROMEDIR & """ && setdll /r " & $CHROMEEXE
			Run ( @ComSpec & " /c " & $CMD , "" , @SW_HIDE )
			Sleep ( 1000 )
			If FileExists ( $CHROMEDIR & "\" & $CHROMEEXE & "~" ) Then
				If ProcessExists ( """" & $CHROMEEXE & """" ) Then
					MsgBox ( 0 , "MyBrowser" , $REMOVEGC1 , 0 , $HSETTINGS )
				Else
					MsgBox ( 0 , "MyBrowser" , $REMOVEGC2 , 0 , $HSETTINGS )
				EndIf
				FileDelete ( $CHROMEDIR & "\" & $CHROMEEXE & "~" )
				FileDelete ( $GREENCHROMEDLL )
				If FileExists ( $GREENCHROMEINI ) Then FileDelete ( $GREENCHROMEINI )
				IniWrite ( $INIFILE , "Settings" , "GreenChrome" , 0 )
				GUICtrlSetData ( $SETGC , LANG ( "GUI" , "setgcon" , "Inject GreenChrome" ) )
				GUICtrlSetTip ( $SETGC , LANG ( "GUI" , "setgconTips" , "Release and inject GreenChrome" ) )
				GUICtrlSetState ( $GCSETTING , $GUI_DISABLE )
				GUICtrlSetState ( $SETCPP , $GUI_ENABLE )
				GUICtrlSetState ( $CPPAUTOSET , $GUI_ENABLE )
			EndIf
			If FileExists ( $CHROMEDIR & "\" & $CHROMEEXE & "#" ) Then
				If Not ProcessExists ( """" & $CHROMEEXE & """" ) Then FileDelete ( $CHROMEDIR & "\" & $CHROMEEXE & "#" )
				MsgBox ( 64 , "MyBrowser" , $REMOVEGC3 , 0 , $HSETTINGS )
			EndIf
			FileDelete ( $SETDLL )
		EndIf
	Else
		$MSG = MsgBox ( 64 + 4 , "MyBrowser" , $NOTFOUND & """" & $CHROMEPATH & """" & $PLEASEDOWNLOAD , 0 , $HSETTINGS )
		If $MSG = 6 Then
			GUI_START_END_CHROMEUPDATE ( )
		EndIf
	EndIf
EndFunc
Func GUI_GCSETTING ( )
	If FileExists ( $CHROMEPATH ) Then
		If _WINAPI_GETBINARYTYPE ( $CHROMEPATH ) Then
			Switch @extended
			Case $SCS_32BIT_BINARY , $SCS_64BIT_BINARY
		Case Else
				MsgBox ( 64 , "MyBrowser" , """" & $CHROMEPATH & """" & $WUXIAOAPP & $PLEASECHECK , 0 , $HSETTINGS )
				Return
			EndSwitch
		Else
			MsgBox ( 64 , "MyBrowser" , """" & $CHROMEPATH & """" & $WUXIAOAPP & $PLEASECHECK , 0 , $HSETTINGS )
			Return
		EndIf
		$GREENCHROMEDLL = $CHROMEDIR & "\GreenChrome.dll"
		$GREENCHROMEINI = $CHROMEDIR & "\GreenChrome.ini"
		If FileExists ( $GREENCHROMEDLL ) Then
			If Not FileExists ( $GREENCHROMEINI ) Then
				MsgBox ( 64 , "MyBrowser" , $NOTFOUND & """" & $GREENCHROMEINI & """" & $PLEASECHECK , 0 , $HSETTINGS )
				Return
			EndIf
		Else
			If FileExists ( $GREENCHROMEINI ) Then
				MsgBox ( 64 , "MyBrowser" , $NOTFOUND & """" & $GREENCHROMEDLL & """" & $PLEASECHECK , 0 , $HSETTINGS )
			Else
				MsgBox ( 64 , "MyBrowser" , $NOTFOUND & """" & $GREENCHROMEDLL & """" & $AND & """" & $GREENCHROMEINI & """" & $PLEASECHECK , 0 , $HSETTINGS )
			EndIf
			Return
		EndIf
		$CMD = "cd /d """ & $CHROMEDIR & """ && GreenChrome.ini"
		Run ( @ComSpec & " /c " & $CMD , "" , @SW_HIDE )
	Else
		$MSG = MsgBox ( 64 + 4 , "MyBrowser" , $NOTFOUND & """" & $CHROMEPATH & """" & $PLEASEDOWNLOAD , 0 , $HSETTINGS )
		If $MSG = 6 Then
			GUI_START_END_CHROMEUPDATE ( )
		EndIf
	EndIf
EndFunc
Func GUI_GCAUTOSET ( )
	If GUICtrlRead ( $GCAUTOSET ) = $GUI_CHECKED Then
		IniWrite ( $INIFILE , "Settings" , "GreenChromeAuto" , 1 )
	ElseIf GUICtrlRead ( $GCAUTOSET ) = $GUI_UNCHECKED Then
		IniWrite ( $INIFILE , "Settings" , "GreenChromeAuto" , 0 )
	EndIf
EndFunc
Func GUI_SETAPION ( )
	; The upstream build shipped a Google API key, OAuth client id and client secret
	; as literals and wrote them into the user environment with setx. Redistributing
	; someone else's credential is not something this fork does.
	MsgBox ( 0 , "MyBrowser" , LANG ( "GUI" , "GoogleApiRemoved" , "This build does not include Google API credentials. Set GOOGLE_API_KEY, GOOGLE_DEFAULT_CLIENT_ID and GOOGLE_DEFAULT_CLIENT_SECRET yourself if you need them." ) , 0 , $HSETTINGS )
EndFunc
Func GUI_SETAPINO ( )
	_RUNDOS ( "setx GOOGLE_API_KEY no" & "&setx GOOGLE_DEFAULT_CLIENT_ID no" & "&setx GOOGLE_DEFAULT_CLIENT_SECRET no" )
	MsgBox ( 0 , "MyBrowser" , LANG ( "GUI" , "qingchutishi" , "Clear GoogleAPI key prompt successfully" ) , 0 , $HSETTINGS )
EndFunc
Func GUI_SETAPIOFF ( )
	_RUNDOS ( "wmic ENVIRONMENT where " & """" & "name='GOOGLE_API_KEY'" & """" & " delete" & "&wmic ENVIRONMENT where " & """" & "name='GOOGLE_DEFAULT_CLIENT_ID'" & """" & " delete" & "&wmic ENVIRONMENT where " & """" & "name='GOOGLE_DEFAULT_CLIENT_SECRET'" & """" & " delete" )
	MsgBox ( 0 , "MyBrowser" , LANG ( "GUI" , "qingchutishi" , "Clear GoogleAPI key prompt successfully" ) , 0 , $HSETTINGS )
EndFunc
Func GUI_EVENTHOTKEY ( $HWND , $IMSG , $IWPARAM , $ILPARAM )
	Switch $IMSG
	Case $WM_CHAR , $WM_SYSCHAR , $WM_KEYDOWN , $WM_SYSKEYDOWN
		If $IWPARAM <> 16 And $IWPARAM <> 17 And $IWPARAM <> 18 And $IWPARAM <> 91 And $IWPARAM <> 92 Then
			If $IWPARAM = 8 Or $IWPARAM = 46 Then
				$KEY = ""
			Else
				$KEY = _WINAPI_GETKEYNAMETEXT ( $ILPARAM )
				If StringLen ( $KEY ) <= 1 Then
					$KEY = StringLower ( $KEY )
				Else
					If StringInStr ( $KEY , " " ) Then
						If $DICKEYS .Exists ( $KEY ) Then
							$KEY = $DICKEYS .Item ( $KEY )
						Else
							$KEY = StringReplace ( $KEY , " " , "" )
						EndIf
					EndIf
					$KEY = "{" & $KEY & "}"
				EndIf
				Local $K
				If _ISPRESSED ( "10" ) Then
					$K &= " + Shift"
				EndIf
				If _ISPRESSED ( "11" ) Then
					$K &= " + Ctrl"
				EndIf
				If _ISPRESSED ( "12" ) Then
					$K &= " + Alt"
				EndIf
				If _ISPRESSED ( "5B" ) Or _ISPRESSED ( "5C" ) Then
					$K &= " + Win"
				EndIf
				If Not $K Then
					$K = "Ctrl"
				Else
					$K = StringTrimLeft ( $K , 3 )
				EndIf
				$KEY = $K & " + " & $KEY
			EndIf
			GUICtrlSetData ( $HBOSSKEY , $KEY )
		EndIf
		Return
	EndSwitch
	Return _WINAPI_CALLWINDOWPROC ( $HWNDPROC , $HWND , $IMSG , $IWPARAM , $ILPARAM )
EndFunc
Func CREATEKEYSDIC ( )
	Local $ODIC = ObjCreate ( "Scripting.Dictionary" )
	$ODIC .Add ( "Page Up" , "PGUP" )
	$ODIC .Add ( "Page Down" , "PGDN" )
	$ODIC .Add ( "Num Lock" , "NUMLOCK" )
	$ODIC .Add ( "Caps Lock" , "CAPSLOCK" )
	$ODIC .Add ( "Scroll Lock" , "SCROLLLOCK" )
	$ODIC .Add ( "Num 0" , "NUMPAD0" )
	$ODIC .Add ( "Num 1" , "NUMPAD1" )
	$ODIC .Add ( "Num 2" , "NUMPAD2" )
	$ODIC .Add ( "Num 3" , "NUMPAD3" )
	$ODIC .Add ( "Num 4" , "NUMPAD4" )
	$ODIC .Add ( "Num 5" , "NUMPAD5" )
	$ODIC .Add ( "Num 6" , "NUMPAD6" )
	$ODIC .Add ( "Num 7" , "NUMPAD7" )
	$ODIC .Add ( "Num 8" , "NUMPAD8" )
	$ODIC .Add ( "Num 9" , "NUMPAD9" )
	$ODIC .Add ( "Num *" , "NUMPADMULT" )
	$ODIC .Add ( "Num +" , "NUMPADADD" )
	$ODIC .Add ( "Num -" , "NUMPADSUB" )
	$ODIC .Add ( "Num /" , "NUMPADDIV" )
	Return $ODIC
EndFunc
Func GUI_LANGSUPPORT ( )
	Local $LINK = IniRead ( $LANGFILE , "Lang" , "LangLink" , "" )
	If $LINK Then
		If StringLeft ( $LINK , 4 ) = "http" Then
			ShellExecute ( $LINK )
		Else
			MsgBox ( 64 , "MyBrowser" , $LINK )
		EndIf
	EndIf
EndFunc
Func GUI_LANGUAGEEVENT ( )
	; The interface is English only; there is nothing to switch.
EndFunc
Func GUI_SAVELANG ( )
	; Kept so an older ini still has something to call. The interface is English only.
	$LANGUAGE = "en-US"
	IniWrite ( $INIFILE , "Settings" , "Language" , $LANGUAGE )
EndFunc
Func GUI_SETPROXY ( )
	Local $LANGPROXYDIRECT = LANG ( "GUI" , "ProxyDirect" , "No proxy" )
	Local $LANGPROXYIE = LANG ( "GUI" , "ProxyIE" , "System proxy" )
	Local $PTYPE = GUICtrlRead ( $HPROXYTYPE )
	If $PTYPE = $LANGPROXYDIRECT Then
		$PROXYTYPE = "DIRECT"
	ElseIf $PTYPE = $LANGPROXYIE Then
		$PROXYTYPE = "SYSTEM"
	Else
		$PROXYTYPE = "HTTP"
	EndIf
	If $PROXYTYPE = "HTTP" Then
		GUICtrlSetState ( $HPROXYSEVER , $GUI_ENABLE )
		GUICtrlSetState ( $HPROXYPORT , $GUI_ENABLE )
		$PROXYSEVER = GUICtrlRead ( $HPROXYSEVER )
		$PROXYPORT = GUICtrlRead ( $HPROXYPORT )
	Else
		GUICtrlSetState ( $HPROXYSEVER , $GUI_DISABLE )
		GUICtrlSetState ( $HPROXYPORT , $GUI_DISABLE )
		If $PROXYTYPE = "SYSTEM" Then
			GETIEPROXY ( $PROXYSEVER , $PROXYPORT )
			_GUICTRLCOMBOBOX_SETEDITTEXT ( $HPROXYSEVER , $PROXYSEVER )
			_GUICTRLCOMBOBOX_SETEDITTEXT ( $HPROXYPORT , $PROXYPORT )
		EndIf
	EndIf
EndFunc
Func GUI_EVENTX86 ( )
	If GUICtrlRead ( $HX86 ) = "x86" Then
		$X86 = 1
	ElseIf GUICtrlRead ( $HX86 ) = "x64" Then
		$X86 = 0
	EndIf
	IniWrite ( $INIFILE , "Settings" , "x86" , $X86 )
	AdlibRegister ( "GUI_ShowLatestChromeVer" , 1000 )
EndFunc
Func GUI_ADDEXAPP ( )
	Local $PATH
	$PATH = FileOpenDialog ( LANG ( "GUI" , "ChooseExApp" , "Choose external app" ) , @ScriptDir , "All files (*.*)" , 1 + 2 , "" , $HSETTINGS )
	If $PATH = "" Then Return
	$PATH = RELATIVEPATH ( $PATH )
	$EXAPP = GUICtrlRead ( $HEXAPP ) & $PATH & @CRLF
	GUICtrlSetData ( $HEXAPP , $EXAPP )
EndFunc
Func GUI_ADDEXAPP2 ( )
	Local $PATH
	$PATH = FileOpenDialog ( LANG ( "GUI" , "ChooseExApp" , "Choose external app" ) , @ScriptDir , "All files (*.*)" , 1 + 2 , "" , $HSETTINGS )
	If $PATH = "" Then Return
	$PATH = RELATIVEPATH ( $PATH )
	$EXAPP2 = GUICtrlRead ( $HEXAPP2 ) & $PATH & @CRLF
	GUICtrlSetData ( $HEXAPP2 , $EXAPP2 )
EndFunc
Func GUI_RUNINBACKGROUND ( )
	If GUICtrlRead ( $HRUNINBACKGROUND ) = $GUI_CHECKED Then
		Return
	EndIf
	$LANGRUNBACKGROUNDTIPS = LANG ( "GUI" , "RunBackgroundTips" , "If you uncheck this item you should be aware that:\n\n1. Restart MyBrowser after pinning Browser to taskbar or setting Browser as default browser.\n2. Functions followed by ""*"" will not work.\n\nAre you sure you want to uncheck this item?" )
	$MSG = MsgBox ( 36 + 256 , "MyBrowser" , StringFormat ( $LANGRUNBACKGROUNDTIPS , 0 ) , 0 , $HSETTINGS )
	If $MSG <> 6 Then
		GUICtrlSetState ( $HRUNINBACKGROUND , $GUI_CHECKED )
	EndIf
EndFunc
Func GUI_GETCHROMEPATH ( )
	$SCHROMEPATH = FileOpenDialog ( LANG ( "GUI" , "ChooseChromeExe" , "Choose Browser executable" ) , @ScriptDir , "Executable files (*.exe)|All files (*.*)" , 2 , "" , $HSETTINGS )
	If $SCHROMEPATH = "" Then Return
	Local $CHROMEDLL
	SPLITPATH ( $SCHROMEPATH , $CHROMEDIR , $CHROMEEXE )
	If FileExists ( $CHROMEDIR & "\chrome.dll" ) Then
		$CHROMEDLL = StringRegExpReplace ( $SCHROMEPATH , "[^\\]+$" , "chrome.dll" )
	ElseIf FileExists ( $CHROMEDIR & "\msedge.dll" ) Then
		$CHROMEDLL = StringRegExpReplace ( $SCHROMEPATH , "[^\\]+$" , "msedge.dll" )
	ElseIf FileExists ( $CHROMEDIR & "\vivaldi.dll" ) Then
		$CHROMEDLL = StringRegExpReplace ( $SCHROMEPATH , "[^\\]+$" , "vivaldi.dll" )
	ElseIf FileExists ( $CHROMEDIR & "\firefox.exe" ) Then
		$CHROMEDLL = StringRegExpReplace ( $SCHROMEPATH , "[^\\]+$" , "firefox.exe" )
	EndIf
	$CHROMEFILEVERSION = FileGetVersion ( $CHROMEDLL , "FileVersion" )
	GUICtrlSetData ( $HCURRENTVER , $CHROMEFILEVERSION )
	$CHROMEPATH = RELATIVEPATH ( $SCHROMEPATH )
	GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
EndFunc
Func GUI_GETUSERDATADIR ( )
	Local $SUSERDATADIR = FileSelectFolder ( LANG ( "GUI" , "ChooseDataDir" , "Choose a folder for user data" ) , "" , 1 + 4 , @ScriptDir & "\Data" , $HSETTINGS )
	If $SUSERDATADIR <> "" Then
		$USERDATADIR = RELATIVEPATH ( $SUSERDATADIR )
		GUICtrlSetData ( $HUSERDATADIR , $USERDATADIR )
	EndIf
EndFunc
Func GUI_COPYCHROMEFROMSYSTEM ( )
	$CHROMEPATH = GUICtrlRead ( $HCHROMEPATH )
	SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
	$LANGCLOSECHROMETIPS = LANG ( "GUI" , "CloseChromeTips" , "Please close Browser to finish update.\nDo you want to close Browser now?" )
	$CHROMEISRUNNING = CHROMEISRUNNING ( $CHROMEPATH , StringFormat ( $LANGCLOSECHROMETIPS , 0 ) )
	If $CHROMEISRUNNING Then Return
	$LANGCOPYCHROMEFROMSYS = LANG ( "GUI" , "CopyChromeFromSys" , "Copying browser program files ..." )
	_SETSTATUS ( $LANGCOPYCHROMEFROMSYS )
	SplashTextOn ( "MyBrowser" , $LANGCOPYCHROMEFROMSYS , 300 , 100 )
	FileCopy ( $DEFAULTCHROMEDIR & "\*.*" , $CHROMEDIR & "\" , 1 + 8 )
	DirCopy ( $DEFAULTCHROMEDIR & "\" & $DEFAULTCHROMEVER , $CHROMEDIR , 1 )
	SplashOff ( )
	If StringInStr ( $BROWSERTYPE , "Edge" ) Then
		Local $CHROMEDLL = StringRegExpReplace ( $CHROMEPATH , "[^\\]+$" , "msedge.dll" )
	ElseIf StringInStr ( $BROWSERTYPE , "Firefox" ) Then
		Local $CHROMEDLL = StringRegExpReplace ( $CHROMEPATH , "[^\\]+$" , "Firefox.exe" )
	ElseIf StringInStr ( $BROWSERTYPE , "Vivaldi" ) Then
		Local $CHROMEDLL = StringRegExpReplace ( $CHROMEPATH , "[^\\]+$" , "vivaldi.dll" )
	Else
		Local $CHROMEDLL = StringRegExpReplace ( $CHROMEPATH , "[^\\]+$" , "chrome.dll" )
	EndIf
	$CHROMEFILEVERSION = FileGetVersion ( $CHROMEDLL , "FileVersion" )
	GUICtrlSetData ( $HCURRENTVER , $CHROMEFILEVERSION )
	_SETSTATUS ( LANG ( "GUI" , "CopyChromeSuccessful" , "Browser copied successfully!" ) )
EndFunc
Func GUI_SETTINGSOK ( )
	GUI_SETTINGSAPPLY ( )
	If $PLATFORM = "mac" Or $PLATFORM = "linux" Or $PLATFORM = "android" Then Return
	If @error Or $ISUPDATING Then Return
	If ProcessExists ( $ITHREADPID ) Then
		ProcessClose ( $ITHREADPID )
	EndIf
	$SETTINGSOK = 1
EndFunc
Func GUI_SETTINGSAPPLY ( )
	SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
	Local $MSG , $VAR
	FileChangeDir ( @ScriptDir )
	Opt ( "ExpandEnvStrings" , 0 )
	$CHROMEPATH = RELATIVEPATH ( GUICtrlRead ( $HCHROMEPATH ) )
	Local $LANGINTVNEVER = LANG ( "GUI" , "IntvNever" , "Never" )
	Local $LANGINTVEVERYWEEK = LANG ( "GUI" , "IntvEveryWeek" , "Every week" )
	Local $LANGINTVEVERYDAY = LANG ( "GUI" , "IntvEveryDay" , "Every day" )
	Local $LANGINTVEVERYHOUR = LANG ( "GUI" , "IntvEveryHour" , "Every hour" )
	Local $LANGINTVONSTARTUP = LANG ( "GUI" , "IntvOnStartup" , "On startup" )
	Switch GUICtrlRead ( $HUPDATEINTERVAL )
	Case $LANGINTVNEVER
		$UPDATEINTERVAL = - 1
	Case $LANGINTVEVERYWEEK
		$UPDATEINTERVAL = 168
	Case $LANGINTVEVERYDAY
		$UPDATEINTERVAL = 24
	Case $LANGINTVEVERYHOUR
		$UPDATEINTERVAL = 1
Case Else
		$UPDATEINTERVAL = 0
	EndSwitch
	$PLATFORM = GUICtrlRead ( $HPLATFORM )
	$BROWSERTYPE = GUICtrlRead ( $HBROWSERTYPE )
	$CHANNEL = GUICtrlRead ( $HCHANNEL )
	If GUICtrlRead ( $HX86 ) = "x86" Then
		$X86 = 1
	ElseIf GUICtrlRead ( $HX86 ) = "x64" Then
		$X86 = 0
	EndIf
	$CHROMESOURCE = GUICtrlRead ( $HCHROMESOURCE )
	$USERDATADIR = RELATIVEPATH ( GUICtrlRead ( $HUSERDATADIR ) )
	$PLUGINSDIR = RELATIVEPATH ( GUICtrlRead ( $HPLUGINSDIR ) )
	Local $COPYDATA = GUICtrlRead ( $HCOPYDATA )
	If GUICtrlRead ( $HAPPUPDATE ) = $GUI_CHECKED Then
		$APPUPDATE = 1
	Else
		$APPUPDATE = 0
	EndIf
	If GUICtrlRead ( $HRUNINBACKGROUND ) = $GUI_CHECKED Then
		$RUNINBACKGROUND = 1
	Else
		$RUNINBACKGROUND = 0
	EndIf
	$CACHEDIR = GUICtrlRead ( $HCACHEDIR )
	If $CACHEDIR <> "" Then
		$CACHEDIR = RELATIVEPATH ( $CACHEDIR )
	EndIf
	$CACHESIZE = GUICtrlRead ( $HCACHESIZE ) * 1024 * 1024
	If GUICtrlRead ( $HCACHESIZESMART ) = $GUI_CHECKED Then
		$CACHESIZESMART = 1
	Else
		$CACHESIZESMART = 0
	EndIf
	$VAR = GUICtrlRead ( $HPARAMS )
	$VAR = StringStripWS ( $VAR , 3 )
	$PARAMS = StringReplace ( $VAR , Chr ( 13 ) & Chr ( 10 ) , " " )
	$VAR = GUICtrlRead ( $HEXAPP )
	$VAR = StringStripWS ( $VAR , 3 )
	$VAR = StringReplace ( $VAR , @CRLF , "||" )
	$VAR = StringRegExpReplace ( $VAR , "\|+\s*\|+" , "\|\|" )
	$EXAPP = $VAR
	If GUICtrlRead ( $HEXAPPAUTOEXIT ) = $GUI_CHECKED Then
		$EXAPPAUTOEXIT = 1
	Else
		$EXAPPAUTOEXIT = 0
	EndIf
	$VAR = GUICtrlRead ( $HEXAPP2 )
	$VAR = StringStripWS ( $VAR , 3 )
	$VAR = StringReplace ( $VAR , @CRLF , "||" )
	$VAR = StringRegExpReplace ( $VAR , "\|+\s*\|+" , "\|\|" )
	$EXAPP2 = $VAR
	GUI_SETPROXY ( )
	GUI_SAVELANG ( )
	$DOWNLOADTHREADS = GUICtrlRead ( $HDOWNLOADTHREADS )
	IniWrite ( $INIFILE , "Settings" , "UserDataDir" , $USERDATADIR )
	IniWrite ( $INIFILE , "Settings" , "Params" , $PARAMS )
	IniWrite ( $INIFILE , "Settings" , "UpdateInterval" , $UPDATEINTERVAL )
	IniWrite ( $INIFILE , "Settings" , "Platform" , $PLATFORM )
	IniWrite ( $INIFILE , "Settings" , "BrowserType" , $BROWSERTYPE )
	IniWrite ( $INIFILE , "Settings" , "Channel" , $CHANNEL )
	IniWrite ( $INIFILE , "Settings" , "x86" , $X86 )
	IniWrite ( $INIFILE , "Settings" , "ChromeSource" , $CHROMESOURCE )
	IniWrite ( $INIFILE , "Settings" , "PluginsDir" , $PLUGINSDIR )
	IniWrite ( $INIFILE , "Settings" , "CacheDir" , $CACHEDIR )
	IniWrite ( $INIFILE , "Settings" , "CacheSize" , $CACHESIZE )
	IniWrite ( $INIFILE , "Settings" , "CacheSizeSmart" , $CACHESIZESMART )
	IniWrite ( $INIFILE , "Settings" , "RunInBackground" , $RUNINBACKGROUND )
	IniWrite ( $INIFILE , "Settings" , "AppUpdate" , $APPUPDATE )
	IniWrite ( $INIFILE , "Settings" , "ProxyType" , $PROXYTYPE )
	IniWrite ( $INIFILE , "Settings" , "UpdateProxy" , $PROXYSEVER )
	IniWrite ( $INIFILE , "Settings" , "UpdatePort" , $PROXYPORT )
	IniWrite ( $INIFILE , "Settings" , "DownloadThreads" , $DOWNLOADTHREADS )
	$VAR = $EXAPP
	If StringRegExp ( $VAR , "^"".*""$" ) Then $VAR = """" & $VAR & """"
	IniWrite ( $INIFILE , "Settings" , "ExApp" , $VAR )
	IniWrite ( $INIFILE , "Settings" , "ExAppAutoExit" , $EXAPPAUTOEXIT )
	$VAR = $EXAPP2
	If StringRegExp ( $VAR , "^"".*""$" ) Then $VAR = """" & $VAR & """"
	IniWrite ( $INIFILE , "Settings" , "ExApp2" , $VAR )
	$BOSSKEY = ""
	$KEY = GUICtrlRead ( $HBOSSKEY )
	If $KEY Then
		$BOSSKEY = StringStripWS ( $KEY , 8 )
		$BOSSKEY = StringReplace ( $BOSSKEY , "+" , "" )
		$BOSSKEY = StringReplace ( $BOSSKEY , "Shift" , "+" )
		$BOSSKEY = StringReplace ( $BOSSKEY , "Ctrl" , "^" )
		$BOSSKEY = StringReplace ( $BOSSKEY , "Alt" , "!" )
		$BOSSKEY = StringReplace ( $BOSSKEY , "Win" , "#" )
	EndIf
	If GUICtrlRead ( $HHIDE2TRAY ) = $GUI_CHECKED Then
		$HIDE2TRAY = 1
	Else
		$HIDE2TRAY = 0
	EndIf
	Local $MBUTTON = LANG ( "GUI" , "MiddleButton" , "Middle button" )
	Local $DBCLICK = LANG ( "GUI" , "DoubleClick" , "Double click" )
	If GUICtrlRead ( $HBOSSKEYM ) <> $GUI_CHECKED Then
		$BOSSKEYM = ""
	Else
		If GUICtrlRead ( $HBOSSKEYM1 ) = $MBUTTON Then
			If GUICtrlRead ( $HBOSSKEYM2 ) = $DBCLICK Then
				$BOSSKEYM = $AU3_MDCLICK
			Else
				$BOSSKEYM = $AU3_MDROP
			EndIf
		Else
			If GUICtrlRead ( $HBOSSKEYM2 ) = $DBCLICK Then
				$BOSSKEYM = $AU3_RDCLICK
			Else
				$BOSSKEYM = $AU3_RDROP
			EndIf
		EndIf
	EndIf
	$INIFILE1 = $CHROMEDIR & "\TabPlus.ini"
	If GUICtrlRead ( $HTABPLUS ) = $GUI_CHECKED Then
		$TABPLUS = 1
		If Not FileExists ( $INIFILE1 ) Then FileInstall ( "TabPlus.ini" , $INIFILE1 , 1 )
		$MOUSECLICK2CLOSETAB1 = IniRead ( $INIFILE1 , "MouseSettings" , "doubleclick" , "Check" )
		$RIGHTCLICK2CLOSETAB1 = IniRead ( $INIFILE1 , "MouseSettings" , "rightclick" , "Check" )
		$MOUSE2SWITCHTAB1 = IniRead ( $INIFILE1 , "MouseSettings" , "scrolltab" , "Check" )
	Else
		$TABPLUS = 0
	EndIf
	$MOUSECLICK2CLOSETAB = ""
	If GUICtrlRead ( $HDOUBLECLICK2CLOSETAB ) = $GUI_CHECKED Then
		$MOUSECLICK2CLOSETAB &= "|" & $AU3_LDCLICK
		If GUICtrlRead ( $HTABPLUS ) = $GUI_CHECKED Then
			$MOUSECLICK2CLOSETAB1 = IniWrite ( $INIFILE1 , "MouseSettings" , "doubleclick" , "Check" )
		EndIf
	Else
		If GUICtrlRead ( $HTABPLUS ) = $GUI_CHECKED Then
			$MOUSECLICK2CLOSETAB1 = IniWrite ( $INIFILE1 , "MouseSettings" , "doubleclick" , "unCheck" )
		EndIf
	EndIf
	If GUICtrlRead ( $HRIGHTCLICK2CLOSETAB ) = $GUI_CHECKED Then
		$MOUSECLICK2CLOSETAB &= "|" & $AU3_RCLICK
		If GUICtrlRead ( $HTABPLUS ) = $GUI_CHECKED Then
			$RIGHTCLICK2CLOSETAB1 = IniWrite ( $INIFILE1 , "MouseSettings" , "rightclick" , "Check" )
		EndIf
	Else
		If GUICtrlRead ( $HTABPLUS ) = $GUI_CHECKED Then
			$RIGHTCLICK2CLOSETAB1 = IniWrite ( $INIFILE1 , "MouseSettings" , "rightclick" , "unCheck" )
		EndIf
	EndIf
	$MOUSECLICK2CLOSETAB = StringTrimLeft ( $MOUSECLICK2CLOSETAB , 1 )
	If GUICtrlRead ( $HMOUSE2SWITCHTAB ) = $GUI_CHECKED Then
		$MOUSE2SWITCHTAB = $AU3_WHEELDOWN & "|" & $AU3_WHEELUP
		If GUICtrlRead ( $HTABPLUS ) = $GUI_CHECKED Then
			$MOUSE2SWITCHTAB1 = IniWrite ( $INIFILE1 , "MouseSettings" , "scrolltab" , "Check" )
		EndIf
	Else
		$MOUSE2SWITCHTAB = ""
		If GUICtrlRead ( $HTABPLUS ) = $GUI_CHECKED Then
			$MOUSE2SWITCHTAB1 = IniWrite ( $INIFILE1 , "MouseSettings" , "scrolltab" , "unCheck" )
		EndIf
	EndIf
	If GUICtrlRead ( $HKEEPLASTTAB ) = $GUI_CHECKED Then
		$KEEPLASTTAB = 1
	Else
		$KEEPLASTTAB = 0
	EndIf
	If GUICtrlRead ( $AMOUSEINC ) = $GUI_CHECKED Then
		$MOUSEINCA = 1
		If ProcessExists ( $CHROMEEXE ) Then
			If Not FileExists ( $CHROMEDIR & "\MouseInc.exe" ) Then FileInstall ( "MouseInc.exe" , $CHROMEDIR & "\MouseInc.exe" , 1 )
			If Not FileExists ( $CHROMEDIR & "\MouseInc.Settings.zip" ) Then FileInstall ( "MouseInc.Settings.zip" , $CHROMEDIR & "\MouseInc.Settings.zip" , 1 )
			If Not FileExists ( $CHROMEDIR & "\MouseInc.json" ) Then FileInstall ( "MouseInc.json" , $CHROMEDIR & "\MouseInc.json" , 1 )
		EndIf
	Else
		$MOUSEINCA = 0
	EndIf
	If GUICtrlRead ( $BMOUSEINC ) = $GUI_CHECKED Then
		$MOUSEINCB = 1
	Else
		$MOUSEINCB = 0
	EndIf
	If GUICtrlRead ( $HHOOKBOX ) = $GUI_CHECKED Then
		$HOOKBOX = 1
		If ProcessExists ( $CHROMEEXE ) Then
			$HOOKDLL = $CHROMEDIR & "\hook.dll"
			If _WINAPI_GETBINARYTYPE ( $CHROMEPATH ) Then
				Switch @extended
				Case $SCS_32BIT_BINARY
					If Not FileExists ( $HOOKDLL ) Then FileInstall ( "hook.dll" , $HOOKDLL , 1 )
				Case $SCS_64BIT_BINARY
					If Not FileExists ( $HOOKDLL ) Then FileInstall ( "hook64.dll" , $HOOKDLL , 1 )
				EndSwitch
			EndIf
		EndIf
	Else
		$HOOKBOX = 0
	EndIf
	If $TABPLUS Then
		If GUICtrlRead ( $HDOUBLECLICK2CLOSETAB ) = $GUI_CHECKED Then $MOUSECLICK2CLOSETAB3 = "Check"
		If GUICtrlRead ( $HDOUBLECLICK2CLOSETAB ) = $GUI_UNCHECKED Then $MOUSECLICK2CLOSETAB3 = "unCheck"
		If GUICtrlRead ( $HRIGHTCLICK2CLOSETAB ) = $GUI_CHECKED Then $RIGHTCLICK2CLOSETAB3 = "Check"
		If GUICtrlRead ( $HRIGHTCLICK2CLOSETAB ) = $GUI_UNCHECKED Then $RIGHTCLICK2CLOSETAB3 = "unCheck"
		If GUICtrlRead ( $HMOUSE2SWITCHTAB ) = $GUI_CHECKED Then $MOUSE2SWITCHTAB3 = "Check"
		If GUICtrlRead ( $HMOUSE2SWITCHTAB ) = $GUI_UNCHECKED Then $MOUSE2SWITCHTAB3 = "unCheck"
		If $MOUSECLICK2CLOSETAB2 <> $MOUSECLICK2CLOSETAB3 Or $RIGHTCLICK2CLOSETAB2 <> $RIGHTCLICK2CLOSETAB3 Or $MOUSE2SWITCHTAB2 <> $MOUSE2SWITCHTAB3 Then
			If ProcessExists ( $CHROMEEXE ) Then
				If ProcessExists ( "TabPlus.exe" ) Then ProcessClose ( "TabPlus.exe" )
				$CMD = "cd /d """ & $CHROMEDIR & """ && start /b TabPlus.exe"
				Run ( @ComSpec & " /c " & $CMD , "" , @SW_HIDE )
			EndIf
		EndIf
	EndIf
	IniWrite ( $INIFILE , "Settings" , "Bosskey" , $BOSSKEY )
	IniWrite ( $INIFILE , "Settings" , "BosskeyM" , $BOSSKEYM )
	IniWrite ( $INIFILE , "Settings" , "Hide2Tray" , $HIDE2TRAY )
	IniWrite ( $INIFILE , "Settings" , "MouseClick2CloseTab" , $MOUSECLICK2CLOSETAB )
	IniWrite ( $INIFILE , "Settings" , "Mouse2SwitchTab" , $MOUSE2SWITCHTAB )
	IniWrite ( $INIFILE , "Settings" , "KeepLastTab" , $KEEPLASTTAB )
	IniWrite ( $INIFILE , "Settings" , "MouseIncA" , $MOUSEINCA )
	IniWrite ( $INIFILE , "Settings" , "MouseIncB" , $MOUSEINCB )
	IniWrite ( $INIFILE , "Settings" , "TabPlus" , $TABPLUS )
	IniWrite ( $INIFILE , "Settings" , "HookBox" , $HOOKBOX )
	If Not FileExists ( FULLPATH ( $CHROMEPATH ) ) Then
		If StringInStr ( $PLATFORM , "mac" ) Or StringInStr ( $PLATFORM , "linux" ) Or StringInStr ( $PLATFORM , "android" ) Then
		Else
			$LANGCHROMENOTEXISTSTIPS = LANG ( "GUI" , "ChromeNotExistsTips" , "No Browser found, please re-set the path or you can download it:\n%s\n\nDownload latest Browser now?" )
			Local $MSG = MsgBox ( 36 , "MyBrowser" , StringFormat ( $LANGCHROMENOTEXISTSTIPS , $CHROMEPATH ) , 0 , $HSETTINGS )
			If $MSG <> 6 Then
				GUICtrlSetState ( $HCHROMEPATH , $GUI_FOCUS )
				Return SetError ( 1 )
			Else
				GUI_START_END_CHROMEUPDATE ( )
			EndIf
		EndIf
	EndIf
	IniWrite ( $INIFILE , "Settings" , "ChromePath" , $CHROMEPATH )
	Opt ( "ExpandEnvStrings" , 1 )
	If StringInStr ( IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) , "Firefox" ) Then
		Local $CHANNEL = GUICtrlRead ( $HCHANNEL )
		Local $CHANNELPATH = StringRegExpReplace ( $CHROMEPATH , "\\?[^\\]+$" , "" ) & "\defaults\pref\channel-prefs.js"
		Local $VAR = FileRead ( $CHANNELPATH )
		If Not StringInStr ( $VAR , "pref(""app.update.channel"", """ & $CHANNEL & """);" ) Then
			FileDelete ( $CHANNELPATH )
			FileWrite ( $CHANNELPATH , "// Changed by MyFirefox" & @CRLF & "pref(""app.update.channel"", """ & $CHANNEL & """);" & @CRLF )
		EndIf
	EndIf
	If StringInStr ( $PLATFORM , "win" ) Then
		If StringInStr ( $BROWSERTYPE , "Chrome" ) Or StringInStr ( $BROWSERTYPE , "Chromium" ) Then
			If $COPYDATA = $GUI_CHECKED Then
				Local $LOCKFILE = $USERDATADIR & "\lockfile"
				While 1
					If FileExists ( $LOCKFILE ) And FileDelete ( $LOCKFILE ) = 0 Then
						$LANGCOPYDATATIPS = LANG ( "GUI" , "CopyDataTips" , "Copying User data failed due to the browser is running now!\nPlease close Browser to continue." )
						$MSG = MsgBox ( 17 , "MyBrowser" , StringFormat ( $LANGCOPYDATATIPS , 0 ) )
						If $MSG <> 1 Then ExitLoop
					Else
						$LANGCOPYINGUSERDATA = LANG ( "GUI" , "CopyingUserData" , "Copying browser user data ..." )
						_SETSTATUS ( $LANGCOPYINGUSERDATA )
						SplashTextOn ( "MyBrowser" , $LANGCOPYINGUSERDATA , 300 , 100 )
						; Import only what is missing. Overwriting wholesale would replace the
						; portable profile - logins, cookies, extensions - with the system one.
						Local $VAR = DirCopy ( $DEFAULTUSERDATADIR , $USERDATADIR , 0 )
						_LOG ( "profile import from " & $DEFAULTUSERDATADIR & " (no overwrite): " & $VAR )
						SplashOff ( )
						If $VAR Then
							_SETSTATUS ( LANG ( "GUI" , "CopyDataSuccess" , "Extraction of configuration file successful!" ) )
						Else
							_SETSTATUS ( LANG ( "GUI" , "CopyDataFail" , "Failed to extract configuration file!" ) )
						EndIf
						ExitLoop
					EndIf
				WEnd
				GUICtrlSetState ( $HCOPYDATA , $GUI_UNCHECKED )
			EndIf
		EndIf
	EndIf
	If Not FileExists ( $USERDATADIR ) Then
		DirCreate ( $USERDATADIR )
	EndIf
	If StringInStr ( IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) , "Firefox" ) Then
		If $PLUGINSDIR <> "" And Not FileExists ( $PLUGINSDIR ) Then
			DirCreate ( $PLUGINSDIR )
		EndIf
	EndIf
EndFunc
Func GUI_CHECKPLATFORM ( )
	$CHANNEL = GUICtrlRead ( $HCHANNEL )
	$BROWSERTYPE = GUICtrlRead ( $HBROWSERTYPE )
	$PLATFORM = GUICtrlRead ( $HPLATFORM )
	If $PLATFORM = "win" Then
		If $BROWSERTYPE <> "Firefox" Then
			GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCESYS & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
		EndIf
		GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Edge|Brave|Firefox|Vivaldi|Cent|Supermium|Cromite" , $BROWSERTYPE )
		If $BROWSERTYPE = "Firefox" Then
			If $CHANNEL = "" Then
				GUICtrlSetState ( $HCHANNEL , $GUI_ENABLE )
				GUICtrlSetData ( $HCHANNEL , "|Release|ESR|Beta|Dev|Nightly" , "Release" )
			EndIf
		EndIf
		GUICtrlSetState ( $HX86 , $GUI_ENABLE )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_ENABLE )
	ElseIf $PLATFORM = "mac" Then
		GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG , $GUANFANG )
		If $BROWSERTYPE = "Chrome" Or $BROWSERTYPE = "Chromium" Or $BROWSERTYPE = "Firefox" Or $BROWSERTYPE = "Vivaldi" Or $BROWSERTYPE = "Cent" Then
			If $BROWSERTYPE = "Chromium" Or $BROWSERTYPE = "Firefox" Then
				GUICtrlSetData ( $HCHANNEL , "" )
				GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
			EndIf
			GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Firefox" , $BROWSERTYPE )
		ElseIf $BROWSERTYPE = "Edge" Or $BROWSERTYPE = "Brave" Then
			GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Firefox" , "Chrome" )
			$BROWSERTYPE = "Chrome"
		EndIf
		GUICtrlSetState ( $HX86 , $GUI_DISABLE )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_DISABLE )
	ElseIf $PLATFORM = "linux" Then
		GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG , $GUANFANG )
		If $BROWSERTYPE = "Chrome" Or $BROWSERTYPE = "Edge" Or $BROWSERTYPE = "Brave" Or $BROWSERTYPE = "Vivaldi" Or $BROWSERTYPE = "Cent" Then
			GUICtrlSetData ( $HBROWSERTYPE , "|Chromium|Firefox" , "Chromium" )
		ElseIf $BROWSERTYPE = "Chromium" Or $BROWSERTYPE = "Firefox" Then
			GUICtrlSetData ( $HBROWSERTYPE , "|Chromium|Firefox" , $BROWSERTYPE )
		EndIf
		GUICtrlSetData ( $HCHANNEL , "" )
		GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		GUICtrlSetState ( $HX86 , $GUI_ENABLE )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_DISABLE )
	ElseIf $PLATFORM = "android" Then
		GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG , $GUANFANG )
		GUICtrlSetData ( $HBROWSERTYPE , "|Chromium" , "Chromium" )
		GUICtrlSetData ( $HCHANNEL , "" )
		GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		GUICtrlSetState ( $HX86 , $GUI_DISABLE )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_DISABLE )
	EndIf
	AdlibRegister ( "GUI_ShowLatestChromeVer" , 1000 )
EndFunc
Func GUI_CHECKBROWSERTYPE ( )
	$CHANNEL = GUICtrlRead ( $HCHANNEL )
	$BROWSERTYPE = GUICtrlRead ( $HBROWSERTYPE )
	$PLATFORM = GUICtrlRead ( $HPLATFORM )
	If $BROWSERTYPE = "Chrome" Then
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Chrome" )
		If $PLATFORM = "win" Then
			GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCESYS & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
		EndIf
		$CHROMEPATH = RELATIVEPATH ( $CHROMEPATH )
		GUICtrlSetState ( $HSETTINGSOK , $GUI_ENABLE )
		GUICtrlSetState ( $HX86 , $GUI_ENABLE )
		SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
		$CHROMEEXE = "chrome.exe"
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\chrome.exe" )
		$CHROMEPATH = $CHROMEDIR & "\" & $CHROMEEXE
		GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		If $CHANNEL = "Release" Or $CHANNEL = "ESR" Or $CHANNEL = "Nightly" Or $CHANNEL = "" Then
			If $CHANNEL = "" Then
				GUICtrlSetState ( $HCHANNEL , $GUI_ENABLE )
			EndIf
			GUICtrlSetData ( $HCHANNEL , "|Stable|Beta|Dev|Canary" , "Stable" )
			$CHANNEL = "Stable"
		ElseIf $CHANNEL = "Beta" Or $CHANNEL = "Dev" Then
			GUICtrlSetData ( $HCHANNEL , "|Stable|Beta|Dev|Canary" , $CHANNEL )
		EndIf
		IniWrite ( $INIFILE , "Settings" , "Channel" , $CHANNEL )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_ENABLE )
	ElseIf $BROWSERTYPE = "Chromium" Then
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Chromium" )
		If $PLATFORM = "win" Then
			GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCESYS & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
		EndIf
		$CHROMEPATH = RELATIVEPATH ( $CHROMEPATH )
		GUICtrlSetState ( $HSETTINGSOK , $GUI_ENABLE )
		GUICtrlSetState ( $HX86 , $GUI_ENABLE )
		SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
		$CHROMEEXE = "chrome.exe"
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\chrome.exe" )
		$CHROMEPATH = $CHROMEDIR & "\" & $CHROMEEXE
		GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		If $PLATFORM = "win" Or $PLATFORM = "mac" Or $PLATFORM = "linux" Then
			GUICtrlSetData ( $HCHANNEL , "" )
			GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		EndIf
		IniWrite ( $INIFILE , "Settings" , "Channel" , "" )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_ENABLE )
	ElseIf $BROWSERTYPE = "Edge" Then
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Edge" )
		GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
		$CHROMEPATH = RELATIVEPATH ( $CHROMEPATH )
		GUICtrlSetState ( $HSETTINGSOK , $GUI_ENABLE )
		SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
		$CHROMEEXE = "msedge.exe"
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\msedge.exe" )
		$CHROMEPATH = $CHROMEDIR & "\" & $CHROMEEXE
		GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		GUICtrlSetState ( $HX86 , $GUI_ENABLE )
		If $CHANNEL = "Release" Or $CHANNEL = "ESR" Or $CHANNEL = "Nightly" Or $CHANNEL = "" Then
			If $CHANNEL = "" Then
				GUICtrlSetState ( $HCHANNEL , $GUI_ENABLE )
			EndIf
			GUICtrlSetData ( $HCHANNEL , "|Stable|Beta|Dev|Canary" , "Stable" )
			$CHANNEL = "Stable"
		ElseIf $CHANNEL = "Beta" Or $CHANNEL = "Dev" Then
			GUICtrlSetData ( $HCHANNEL , "|Stable|Beta|Dev|Canary" , $CHANNEL )
		EndIf
		IniWrite ( $INIFILE , "Settings" , "Channel" , $CHANNEL )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_ENABLE )
	ElseIf $BROWSERTYPE = "Brave" Then
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Brave" )
		GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
		$CHROMEPATH = RELATIVEPATH ( $CHROMEPATH )
		GUICtrlSetState ( $HSETTINGSOK , $GUI_ENABLE )
		GUICtrlSetState ( $HX86 , $GUI_ENABLE )
		SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
		$CHROMEEXE = "brave.exe"
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\brave.exe" )
		$CHROMEPATH = $CHROMEDIR & "\" & $CHROMEEXE
		GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		If $CHANNEL = "Stable" Or $CHANNEL = "ESR" Or $CHANNEL = "Canary" Or $CHANNEL = "" Then
			If $CHANNEL = "" Then
				GUICtrlSetState ( $HCHANNEL , $GUI_ENABLE )
			EndIf
			GUICtrlSetData ( $HCHANNEL , "|Release|Beta|Dev|Nightly" , "Release" )
			$CHANNEL = "Release"
		ElseIf $CHANNEL = "Beta" Or $CHANNEL = "Dev" Then
			GUICtrlSetData ( $HCHANNEL , "|Release|Beta|Dev|Nightly" , $CHANNEL )
		EndIf
		IniWrite ( $INIFILE , "Settings" , "Channel" , $CHANNEL )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_ENABLE )
	ElseIf $BROWSERTYPE = "Vivaldi" Then
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Vivaldi" )
		GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
		$CHROMEPATH = RELATIVEPATH ( $CHROMEPATH )
		If Not FileExists ( $CHROMEPATH ) Then
			GUICtrlSetState ( $HSETTINGSOK , $GUI_DISABLE )
		Else
			GUICtrlSetState ( $HSETTINGSOK , $GUI_ENABLE )
		EndIf
		SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
		$CHROMEEXE = "vivaldi.exe"
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\vivaldi.exe" )
		$CHROMEPATH = $CHROMEDIR & "\" & $CHROMEEXE
		GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		GUICtrlSetData ( $HCHANNEL , "" )
		GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		IniWrite ( $INIFILE , "Settings" , "Channel" , "" )
		GUICtrlSetState ( $HX86 , $GUI_DISABLE )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_ENABLE )
	ElseIf $BROWSERTYPE = "Cent" Then
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Cent" )
		GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
		$CHROMEPATH = RELATIVEPATH ( $CHROMEPATH )
		If Not FileExists ( $CHROMEPATH ) Then
			GUICtrlSetState ( $HSETTINGSOK , $GUI_DISABLE )
		Else
			GUICtrlSetState ( $HSETTINGSOK , $GUI_ENABLE )
		EndIf
		SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
		$CHROMEEXE = "chrome.exe"
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\chrome.exe" )
		$CHROMEPATH = $CHROMEDIR & "\" & $CHROMEEXE
		GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		GUICtrlSetData ( $HCHANNEL , "" )
		GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		IniWrite ( $INIFILE , "Settings" , "Channel" , "" )
		GUICtrlSetState ( $HX86 , $GUI_DISABLE )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_ENABLE )
	ElseIf $BROWSERTYPE = "Firefox" Then
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Firefox" )
		If $PLATFORM = "win" Then
			GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
		EndIf
		$CHROMEPATH = RELATIVEPATH ( $CHROMEPATH )
		If Not FileExists ( $CHROMEPATH ) Then
			GUICtrlSetState ( $HSETTINGSOK , $GUI_DISABLE )
		Else
			GUICtrlSetState ( $HSETTINGSOK , $GUI_ENABLE )
		EndIf
		GUICtrlSetState ( $HX86 , $GUI_ENABLE )
		SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
		$CHROMEEXE = "firefox.exe"
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\firefox.exe" )
		$CHROMEPATH = $CHROMEDIR & "\" & $CHROMEEXE
		GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		If $PLATFORM = "mac" Or $PLATFORM = "linux" Then
			GUICtrlSetData ( $HCHANNEL , "" )
			GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		ElseIf $PLATFORM = "win" Then
			If $CHANNEL = "Stable" Or $CHANNEL = "Canary" Or $CHANNEL = "" Then
				If $CHANNEL = "" Then
					GUICtrlSetState ( $HCHANNEL , $GUI_ENABLE )
				EndIf
				GUICtrlSetData ( $HCHANNEL , "|Release|ESR|Beta|Dev|Nightly" , "Release" )
				$CHANNEL = "Release"
			ElseIf $CHANNEL = "Beta" Or $CHANNEL = "Dev" Then
				GUICtrlSetData ( $HCHANNEL , "|Release|ESR|Beta|Dev|Nightly" , $CHANNEL )
			EndIf
		EndIf
		IniWrite ( $INIFILE , "Settings" , "Channel" , $CHANNEL )
		GUICtrlSetState ( $HCHECKUPDATE , $GUI_ENABLE )
	EndIf
	AdlibRegister ( "GUI_ShowLatestChromeVer" , 1000 )
EndFunc
Func GUI_CHECKCHROME ( )
	$PLATFORM = GUICtrlRead ( $HPLATFORM )
	$BROWSERTYPE = GUICtrlRead ( $HBROWSERTYPE )
	$CHANNEL = GUICtrlRead ( $HCHANNEL )
	If $CHANNEL = "Stable" Then
		IniWrite ( $INIFILE , "Settings" , "Channel" , "Stable" )
	ElseIf $CHANNEL = "Beta" Then
		IniWrite ( $INIFILE , "Settings" , "Channel" , "Beta" )
	ElseIf $CHANNEL = "Dev" Then
		IniWrite ( $INIFILE , "Settings" , "Channel" , "Dev" )
	ElseIf $CHANNEL = "Canary" Then
		IniWrite ( $INIFILE , "Settings" , "Channel" , "Canary" )
	ElseIf $CHANNEL = "Release" Then
		IniWrite ( $INIFILE , "Settings" , "Channel" , "Release" )
	ElseIf $CHANNEL = "ESR" Then
		IniWrite ( $INIFILE , "Settings" , "Channel" , "ESR" )
	ElseIf $CHANNEL = "Nightly" Then
		IniWrite ( $INIFILE , "Settings" , "Channel" , "Nightly" )
	EndIf
	GUI_CHECKCHROMEINSYSTEM ( $PLATFORM , $BROWSERTYPE , $CHANNEL )
	AdlibRegister ( "GUI_ShowLatestChromeVer" , 1000 )
EndFunc
Func GUI_CHECKCHROMEINSYSTEM ( $PLATFORM , $BROWSERTYPE , $CHANNEL )
	Local $DIR , $SUBKEY , $VALUE = "version"
	If StringInStr ( $PLATFORM , "win" ) Then
		If StringInStr ( $BROWSERTYPE , "Chrome" ) Then
			If StringInStr ( $CHANNEL , "Canary" ) Then
				$DEFAULTUSERDATADIR = @LocalAppDataDir & "\Google\Chrome SxS\User Data"
				$DIR = "Google\Chrome SxS\Application"
			Else
				$DEFAULTUSERDATADIR = @LocalAppDataDir & "\Google\Chrome\User Data"
				$DIR = "Google\Chrome\Application"
			EndIf
		ElseIf StringInStr ( $BROWSERTYPE , "Chromium" ) Then
			$DEFAULTUSERDATADIR = @LocalAppDataDir & "\Chromium\User Data"
			$DIR = "Chromium\Application"
		EndIf
	EndIf
	If FileExists ( $DEFAULTUSERDATADIR & "\Local State" ) Then
		GUICtrlSetState ( $HCOPYDATA , $GUI_ENABLE )
	Else
		GUICtrlSetState ( $HCOPYDATA , $GUI_UNCHECKED )
		GUICtrlSetState ( $HCOPYDATA , $GUI_DISABLE )
	EndIf
	Local $PROGRAMFILESDIR , $PROGRAMFILESDIR32
	If @OSArch = "X86" Then
		$PROGRAMFILESDIR32 = @ProgramFilesDir
	Else
		$PROGRAMFILESDIR = RegRead ( "HKLM64\SOFTWARE\Microsoft\Windows\CurrentVersion" , "ProgramFilesDir" )
		$PROGRAMFILESDIR32 = RegRead ( "HKLM64\SOFTWARE\Microsoft\Windows\CurrentVersion" , "ProgramFilesDir (x86)" )
	EndIf
	If $PROGRAMFILESDIR Then
		$DEFAULTCHROMEDIR = $PROGRAMFILESDIR & "\" & $DIR
		If FileExists ( $DEFAULTCHROMEDIR & "\chrome.exe" ) Then
			$DEFAULTCHROMEVER = FINDCHROMEVER ( $DEFAULTCHROMEDIR )
			If $DEFAULTCHROMEVER Then Return 1
		EndIf
	EndIf
	If $PROGRAMFILESDIR32 Then
		$DEFAULTCHROMEDIR = $PROGRAMFILESDIR32 & "\" & $DIR
		If FileExists ( $DEFAULTCHROMEDIR & "\chrome.exe" ) Then
			$DEFAULTCHROMEVER = FINDCHROMEVER ( $DEFAULTCHROMEDIR )
			If $DEFAULTCHROMEVER Then Return 1
		EndIf
	EndIf
	$DEFAULTCHROMEDIR = @LocalAppDataDir & "\" & $DIR
	If FileExists ( $DEFAULTCHROMEDIR & "\chrome.exe" ) Then
		$DEFAULTCHROMEVER = FINDCHROMEVER ( $DEFAULTCHROMEDIR )
		If $DEFAULTCHROMEVER Then
			Return 1
		Else
			$DEFAULTCHROMEDIR = ""
		EndIf
	EndIf
EndFunc
Func FINDCHROMEVER ( $DIR )
	Local $HSEARCH = FileFindFirstFile ( $DIR & "\*.*" )
	If $HSEARCH = - 1 Then Return
	Local $DIRNAME , $VERSION = 0
	While 1
		$DIRNAME = FileFindNextFile ( $HSEARCH )
		If @error Then ExitLoop
		If StringInStr ( FileGetAttrib ( $DIR & "\" & $DIRNAME ) , "D" ) And FileExists ( $DIR & "\" & $DIRNAME & "\chrome.dll" ) Then
			If VERSIONCOMPARE ( $DIRNAME , $VERSION ) Then
				$VERSION = $DIRNAME
			EndIf
		EndIf
	WEnd
	FileClose ( $HSEARCH )
	Return $VERSION
EndFunc
Func GUI_SHOWLATESTCHROMEVER ( )
	AdlibUnRegister ( "GUI_ShowLatestChromeVer" )
	If $ISUPDATING Then Return
	If ProcessExists ( $ITHREADPID ) Then
		_KILLTHREAD ( $ITHREADPID )
	EndIf
	Local $ADLINFO [ 6 ]
	Local $RESPONSETIMER
	GUI_SETPROXY ( )
	$LATESTCHROMEVER = ""
	$LATESTCHROMEURLS = ""
	$ERROR = ""
	GUICtrlSetData ( $HLATESTCHROMEVER , "" )
	_SETVAR ( "DLInfo" , "|||||" )
	_SETVAR ( "ResponseTimer" , _NOWCALC ( ) )
	If $PROXYTYPE = "SYSTEM" Then
		; "System" used to fall through to no proxy whenever no server was typed in.
		$ITHREADPID = _STARTTHREAD ( @ScriptFullPath , $GET_LATEST_CHROME_VER , $PLATFORM , $BROWSERTYPE , $CHANNEL , $X86 , $INIFILE , "SYSTEM" )
	ElseIf $PROXYTYPE = "DIRECT" Or Not $PROXYSEVER Then
		$ITHREADPID = _STARTTHREAD ( @ScriptFullPath , $GET_LATEST_CHROME_VER , $PLATFORM , $BROWSERTYPE , $CHANNEL , $X86 , $INIFILE )
	Else
		$ITHREADPID = _STARTTHREAD ( @ScriptFullPath , $GET_LATEST_CHROME_VER , $PLATFORM , $BROWSERTYPE , $CHANNEL , $X86 , $INIFILE , "HTTP:" & $PROXYSEVER & ":" & $PROXYPORT )
	EndIf
	While 1
		$RESPONSETIMER = _GETVAR ( "ResponseTimer" )
		$ADLINFO = StringSplit ( _GETVAR ( "DLInfo" ) , "|" , 2 )
		If UBound ( $ADLINFO ) >= 6 Then
			_SETSTATUS ( $ADLINFO [ 5 ] )
			If $ADLINFO [ 2 ] Then ExitLoop
		EndIf
		If Not ProcessExists ( $ITHREADPID ) Or _DATEDIFF ( "s" , $RESPONSETIMER , _NOWCALC ( ) ) > 30 Then
			$ERROR = LANG ( "GUI" , "NoResponse" , "Process no response" )
			ExitLoop
		EndIf
		Sleep ( 100 )
	WEnd
	_KILLTHREAD ( $ITHREADPID )
	If $ADLINFO [ 3 ] Then
		$LATESTCHROMEVER = $ADLINFO [ 0 ]
		$LATESTCHROMEURLS = $ADLINFO [ 1 ]
	Else
		If $ADLINFO [ 4 ] Then
			$ERROR = $ADLINFO [ 5 ]
		EndIf
		_SETSTATUS ( LANG ( "GUI" , "GetUpdateInfoFailed" , "Get Browser update info failed" ) & " " & $ERROR )
	EndIf
	If StringInStr ( $BROWSERTYPE , "Firefox" ) Then
		GUICtrlSetData ( $HLATESTCHROMEVER , StringFormat ( LANG ( "GUI" , "FirefoxDownloadUrl" , "Firefox download address" ) ) )
	ElseIf StringInStr ( $BROWSERTYPE , "Vivaldi" ) Then
		GUICtrlSetData ( $HLATESTCHROMEVER , StringFormat ( LANG ( "GUI" , "VivaldiDownloadUrl" , "Vivaldi download address" ) ) )
	ElseIf StringInStr ( $BROWSERTYPE , "Cent" ) Then
		GUICtrlSetData ( $HLATESTCHROMEVER , StringFormat ( LANG ( "GUI" , "CentDownloadUrl" , "Cent download address" ) ) )
	Else
		GUICtrlSetData ( $HLATESTCHROMEVER , $LATESTCHROMEVER )
	EndIf
EndFunc
Func OPENWEBSITE ( )
	; About: author, project, documentation, licence.
	Global $HMAINGUI = GUICreate ( "About MyBrowser" , 460 , 300 )
	GUISetFont ( 9 , 400 , 0 , "Segoe UI" , $HMAINGUI )
	GUISetBkColor ( 0xFFFFFF , $HMAINGUI )

	GUICtrlCreateLabel ( "MyBrowser" , 20 , 18 , - 1 , - 1 )
	GUICtrlSetFont ( - 1 , 16 , 600 , 0 , "Segoe UI" )
	GUICtrlCreateLabel ( "Portable browser launcher  -  version " & $APPVERSION , 20 , 48 , 420 , 20 )

	GUICtrlCreateLabel ( "Author" , 20 , 84 , - 1 , - 1 )
	GUICtrlSetFont ( - 1 , 9 , 600 , 0 , "Segoe UI" )
	GUICtrlCreateLabel ( "Dr Sohil Momin" , 20 , 102 , - 1 , - 1 )

	GUICtrlCreateLabel ( "Project" , 20 , 132 , - 1 , - 1 )
	GUICtrlSetFont ( - 1 , 9 , 600 , 0 , "Segoe UI" )
	Global $LABEL1 = GUICtrlCreateLabel ( "github.com/drsamonline/MyChrome" , 20 , 150 , - 1 , - 1 )
	GUICtrlSetCursor ( - 1 , 0 )
	GUICtrlSetColor ( - 1 , 0x0B61A4 )
	GUICtrlSetOnEvent ( - 1 , "AboutRepo" )

	GUICtrlCreateLabel ( "Documentation" , 20 , 180 , - 1 , - 1 )
	GUICtrlSetFont ( - 1 , 9 , 600 , 0 , "Segoe UI" )
	Global $LABEL2 = GUICtrlCreateLabel ( "drsamonline.github.io/MyChrome" , 20 , 198 , - 1 , - 1 )
	GUICtrlSetCursor ( - 1 , 0 )
	GUICtrlSetColor ( - 1 , 0x0B61A4 )
	GUICtrlSetOnEvent ( - 1 , "AboutDocs" )

	GUICtrlCreateLabel ( "Licence" , 20 , 222 , - 1 , - 1 )
	GUICtrlSetFont ( - 1 , 9 , 600 , 0 , "Segoe UI" )
	GUICtrlCreateLabel ( "GPL-3.0 - free software, no warranty" , 20 , 240 , - 1 , - 1 )

	GUICtrlCreateLabel ( "Sponsor" , 250 , 132 , - 1 , - 1 )
	GUICtrlSetFont ( - 1 , 9 , 600 , 0 , "Segoe UI" )
	Global $LABEL4 = GUICtrlCreateLabel ( "github.com/sponsors/drsamonline" , 250 , 150 , - 1 , - 1 )
	GUICtrlSetCursor ( - 1 , 0 )
	GUICtrlSetColor ( - 1 , 0x0B61A4 )
	GUICtrlSetOnEvent ( - 1 , "AboutSponsor" )
	GUICtrlCreateLabel ( "MyBrowser is free to use. If it saves you" , 250 , 180 , - 1 , - 1 )
	GUICtrlCreateLabel ( "time, a sponsorship keeps it maintained." , 250 , 196 , - 1 , - 1 )

	Global $LABEL3 = GUICtrlCreateButton ( "Close" , 360 , 258 , 80 , 26 )
	GUICtrlSetOnEvent ( - 1 , "CloseWindow" )
	GUISetOnEvent ( - 3 , "CloseWindow" , $HMAINGUI )
	GUISetState ( @SW_SHOW , $HMAINGUI )
EndFunc
Func ABOUTREPO ( )
	ShellExecute ( "https://github.com/drsamonline/MyChrome" )
EndFunc
Func ABOUTSPONSOR ( )
	ShellExecute ( "https://github.com/sponsors/drsamonline" )
EndFunc
Func ABOUTDOCS ( )
	ShellExecute ( "https://drsamonline.github.io/MyChrome/" )
EndFunc
Func CLOSEWINDOW ( )
	GUIDelete ( $HMAINGUI )
EndFunc
Func QQEVENT ( )
	Local $STEXT = GUICtrlRead ( $LABEL1 )
	ClipPut ( $STEXT )
	MsgBox ( 0 , "MyBrowser" , LANG ( "GUI" , "CopyAlready" , "Text copied to clipboard:" ) & @CRLF & $STEXT )
EndFunc
Func CHROMEDOWNEVENT ( )
	ShellExecute ( "https://www.google.com/chrome/" )
EndFunc
Func EDGEDOWNEVENT ( )
	ShellExecute ( "https://www.microsoft.com/edge" )
EndFunc
Func BRAVEDOWNEVENT ( )
	ShellExecute ( "https://brave.com/download/" )
EndFunc
Func FIREFOXDOWNEVENT ( )
	ShellExecute ( "https://www.mozilla.org/firefox/new/" )
EndFunc
Func VIVALDIDOWNEVENT ( )
	ShellExecute ( "https://vivaldi.com/download/" )
EndFunc
Func CENTDOWNEVENT ( )
	ShellExecute ( "https://www.centbrowser.com/" )
EndFunc
Func INSTRUCTIONS ( )
	ShellExecute ( "https://drsamonline.github.io/MyChrome/" )
EndFunc
Func GUI_SHOWURL ( )
	$PLATFORM = GUICtrlRead ( $HPLATFORM )
	$BROWSERTYPE = GUICtrlRead ( $HBROWSERTYPE )
	$CHANNEL = GUICtrlRead ( $HCHANNEL )
	If $BROWSERTYPE = "Vivaldi" Then
		$LATESTCHROMEURLS = "https://vivaldi.com/download/"
	ElseIf $BROWSERTYPE = "Cent" Then
		$LATESTCHROMEURLS = "https://www.centbrowser.com/"
	EndIf
	If $LATESTCHROMEURLS <> "" Then
		Local $HGUI = GUICreate ( "MyBrowser" , 800 , 260 )
		GUISetOnEvent ( $GUI_EVENT_CLOSE , "GUI_ShowUrlExit" )
		GUICtrlCreateLabel ( LANG ( "GUI" , "UpdateUrlTips" , "Select url to download or copy to clipboard" ) , 10 , 10 )
		$HURLLIST = GUICtrlCreateList ( "" , 10 , 40 , 780 , 170 , BitOR ( $WS_BORDER , $WS_VSCROLL ) )
		GUICtrlSetOnEvent ( - 1 , "GUI_ClickToCopyUrl" )
		GUICtrlSetData ( - 1 , StringReplace ( $LATESTCHROMEURLS , " " , "|" ) )
		If $PLATFORM = "win" Then
			If $BROWSERTYPE = "Chrome" Or $BROWSERTYPE = "Chromium" Or $BROWSERTYPE = "Edge" Or $BROWSERTYPE = "Brave" Then
				$HURLCOPY = GUICtrlCreateButton ( LANG ( "GUI" , "UrlCopy" , "Copy" ) , 600 , 220 , 80 , 20 )
				GUICtrlSetOnEvent ( - 1 , "GUI_CopyUrl" )
				$HURLDOWNLOAD = GUICtrlCreateButton ( LANG ( "GUI" , "UrlDownload" , "Download" ) , 700 , 220 , 80 , 20 )
				GUICtrlSetOnEvent ( - 1 , "GUI_DownloadUrl" )
			ElseIf $BROWSERTYPE = "Firefox" Then
				$HURLCOPY = GUICtrlCreateButton ( LANG ( "GUI" , "UrlCopy" , "Copy" ) , 600 , 220 , 80 , 20 )
				GUICtrlSetOnEvent ( - 1 , "GUI_CopyUrl" )
				$HURLDOWNLOAD = GUICtrlCreateButton ( LANG ( "GUI" , "OpenUrl" , "open the Web page" ) , 700 , 220 , 80 , 20 )
				GUICtrlSetOnEvent ( - 1 , "FirefoxdownEvent" )
			ElseIf $BROWSERTYPE = "Vivaldi" Then
				$HURLCOPY = GUICtrlCreateButton ( LANG ( "GUI" , "UrlCopy" , "Copy" ) , 600 , 220 , 80 , 20 )
				GUICtrlSetOnEvent ( - 1 , "GUI_CopyUrl" )
				$HURLDOWNLOAD = GUICtrlCreateButton ( LANG ( "GUI" , "OpenUrl" , "open the Web page" ) , 700 , 220 , 80 , 20 )
				GUICtrlSetOnEvent ( - 1 , "VivaldidownEvent" )
			ElseIf $BROWSERTYPE = "Cent" Then
				$HURLCOPY = GUICtrlCreateButton ( LANG ( "GUI" , "UrlCopy" , "Copy" ) , 600 , 220 , 80 , 20 )
				GUICtrlSetOnEvent ( - 1 , "GUI_CopyUrl" )
				$HURLDOWNLOAD = GUICtrlCreateButton ( LANG ( "GUI" , "OpenUrl" , "open the Web page" ) , 700 , 220 , 80 , 20 )
				GUICtrlSetOnEvent ( - 1 , "CentdownEvent" )
			EndIf
		ElseIf $PLATFORM = "mac" Or $PLATFORM = "linux" Or $PLATFORM = "android" Then
			GUICtrlCreateButton ( LANG ( "GUI" , "UrlCopy" , "Copy" ) , 700 , 220 , 80 , 20 )
			GUICtrlSetOnEvent ( - 1 , "GUI_CopyUrl" )
		EndIf
		$SELECTEDURL = GUICtrlRead ( $HURLLIST )
		If $SELECTEDURL = "" Then
			If $BROWSERTYPE = "Firefox" Or $BROWSERTYPE = "Vivaldi" Or $BROWSERTYPE = "Cent" Then
				GUICtrlSetState ( $HURLCOPY , $GUI_DISABLE )
			Else
				GUICtrlSetState ( $HURLDOWNLOAD , $GUI_DISABLE )
				GUICtrlSetState ( $HURLCOPY , $GUI_DISABLE )
			EndIf
		EndIf
		If $ISUPDATING Then
			GUICtrlSetState ( - 1 , $GUI_DISABLE )
		EndIf
		GUISetState ( @SW_SHOW , $HGUI )
	EndIf
EndFunc
Func GUI_SHOWURLEXIT ( )
	GUIDelete ( @GUI_WinHandle )
EndFunc
Func GUI_CLICKTOCOPYURL ( )
	Local $URL = GUICtrlRead ( $HURLLIST )
	If $URL = "" Then Return
	If MouseClick ( "left" ) Then
		GUICtrlSetState ( $HURLDOWNLOAD , $GUI_ENABLE )
		GUICtrlSetState ( $HURLCOPY , $GUI_ENABLE )
	EndIf
EndFunc
Func GUI_COPYURL ( )
	Local $URL = GUICtrlRead ( $HURLLIST )
	If $URL = "" Then Return
	ClipPut ( $URL )
	MsgBox ( 64 , "MyBrowser" , LANG ( "GUI" , "UrlCopySuccessful" , "The url has been copied to clipboard!" ) , 0 , @GUI_WinHandle )
EndFunc
Func GUI_DOWNLOADURL ( )
	$SELECTEDURL = GUICtrlRead ( $HURLLIST )
	If $SELECTEDURL = "" Then Return
	GUIDelete ( @GUI_WinHandle )
	GUI_START_END_CHROMEUPDATE ( )
EndFunc
Func GUI_EVENTCHROMESOURCE ( )
	$LANGCHROMESOURCESYS = LANG ( "GUI" , "ChromeSourceSys" , "Your system" )
	$LANGCHROMESOURCEINSTALLER = LANG ( "GUI" , "ChromeSourceInstaller" , "Offline installer" )
	Local $SOURCE = GUICtrlRead ( $HCHROMESOURCE )
	If $SOURCE = $LANGCHROMESOURCESYS Then
		If GUI_CHECKCHROMEINSYSTEM ( $PLATFORM , $BROWSERTYPE , $CHANNEL ) Then
			GUI_COPYCHROMEFROMSYSTEM ( )
		Else
			If $BROWSERTYPE = "Chrome" Then
				$LANGNOCHROMEFOUND = LANG ( "GUI" , "NoChromeFound" , "No Chrome (%s) program files found on your system!" )
				MsgBox ( 64 , "MyBrowser" , StringFormat ( $LANGNOCHROMEFOUND , $CHANNEL ) , 0 , $HSETTINGS )
			ElseIf $BROWSERTYPE = "Chromium" Then
				$LANGNOCHROMEFOUND = LANG ( "GUI" , "NoChromiumFound" , "No Chromium (%s) program files found on your system!" )
				MsgBox ( 64 , "MyBrowser" , $LANGNOCHROMEFOUND , 0 , $HSETTINGS )
			EndIf
		EndIf
		_GUICTRLCOMBOBOX_SELECTSTRING ( $HCHROMESOURCE , $CHROMESOURCE )
	ElseIf $SOURCE = $LANGCHROMESOURCEINSTALLER Then
		Local $INSTALLER = FileOpenDialog ( LANG ( "GUI" , "ChooseInstaller" , "Choose Browser installer" ) , @ScriptDir , "Executable files (*.exe)" , 1 + 2 , "" , $HSETTINGS )
		If $INSTALLER <> "" Then
			$CHROMEPATH = GUICtrlRead ( $HCHROMEPATH )
			$CHROMEPATH = FULLPATH ( $CHROMEPATH )
			SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
			If FileExists ( $CHROMEDIR ) Then
				$CHROMEDIR = RELATIVEPATH ( $CHROMEDIR )
				If $CHROMEDIR = "." Then
					$FUGAI = _PROMPT ( 64 + 4 , $CHROMEEXE & $AND & @ScriptName & StringFormat ( LANG ( "GUI" , "fugaigengxin1" , "If set in the same directory (not recommended), the update will be overwritten. Do you want to continue?" ) ) , 7 )
					If $FUGAI <> 6 Then
						ENDUPDATE ( )
						Return
					EndIf
				Else
					$FUGAI = _PROMPT ( 64 + 3 , StringFormat ( LANG ( "GUI" , "fugaigengxin2" , "Overwrite updates? \n\n [Yes]: Overwrite updates immediately\n [No]: Update after deleting the original program directory [Danger: Please note that you back up important files]\n [Cancel]: Cancel this operation" ) ) , 6 )
					If $FUGAI = 7 Or $FUGAI = 6 Then
						If IniRead ( $INIFILE , "Settings" , "GreenChrome" , "" ) = 1 Then
							GUICtrlSetData ( $SETGC , LANG ( "GUI" , "setgcon" , "Inject GreenChrome" ) )
							GUICtrlSetTip ( $SETGC , LANG ( "GUI" , "setgconTips" , "Release and inject GreenChrome" ) )
							GUICtrlSetState ( $GCSETTING , $GUI_DISABLE )
							GUICtrlSetState ( $SETGC , $GUI_ENABLE )
							IniWrite ( $INIFILE , "Settings" , "GreenChrome" , 0 )
						EndIf
						If ProcessExists ( $CHROMEEXE ) Then
							$FUGAI2 = _PROMPT ( 64 + 1 , StringFormat ( LANG ( "GUI" , "fugaigengxin3" , "It is detected that the browser is running. Do you want to close the browser and update? \n\n[OK]: Update after closing browsing\n[Cancel]: Do not update" ) ) , 2 )
							If $FUGAI2 = 1 Then
								ProcessClose ( $CHROMEEXE )
								Sleep ( 2000 )
							EndIf
							If $FUGAI2 = 2 Then
								ENDUPDATE ( )
								Return
							EndIf
						EndIf
						If $FUGAI = 7 Then
							DirRemove ( FULLPATH ( $CHROMEDIR ) , 1 )
						EndIf
					ElseIf $FUGAI = 2 Then
						ENDUPDATE ( )
						Return
					EndIf
				EndIf
			EndIf
			INSTALLCHROME ( $INSTALLER )
			AdlibRegister ( "GUI_ShowLatestChromeVer" , 500 )
			ENDUPDATE ( )
		EndIf
		_GUICTRLCOMBOBOX_SELECTSTRING ( $HCHROMESOURCE , $CHROMESOURCE )
	Else
		$CHROMESOURCE = $SOURCE
		$GET_LATEST_CHROME_VER = "get_latest_chrome_ver"
		AdlibRegister ( "GUI_ShowLatestChromeVer" , 1000 )
	EndIf
EndFunc
Func GUI_CHECKTHREADSNUM ( )
	Local $THREADS = GUICtrlRead ( $HDOWNLOADTHREADS )
	If $THREADS > 10 Then
		GUICtrlSetData ( $HDOWNLOADTHREADS , 10 )
	ElseIf $THREADS < 1 Then
		GUICtrlSetData ( $HDOWNLOADTHREADS , 1 )
	EndIf
EndFunc
Func GUI_START_END_CHROMEUPDATE ( )
	If Not $ISUPDATING Then
		$ISUPDATING = 1
		_KILLTHREAD ( $ITHREADPID )
		GUICtrlSetState ( $SETGC , $GUI_DISABLE )
		Local $BROWSERTYPE = GUICtrlRead ( $HBROWSERTYPE )
		If $BROWSERTYPE = "Vivaldi" Then
			$MSG = MsgBox ( 32 + 4 , "MyBrowser" , StringFormat ( LANG ( "GUI" , "openvivaldidownload" , "Do you want to open the Vivaldi web download link?" ) ) , 0 , $HSETTINGS )
			If $MSG = 6 Then
				ShellExecute ( "https://vivaldi.com/download/" )
			EndIf
			$ISUPDATING = 0
		ElseIf $BROWSERTYPE = "Cent" Then
			$MSG = MsgBox ( 32 + 4 , "MyBrowser" , StringFormat ( LANG ( "GUI" , "opencentdownload" , "Do you want to open the Cent web download link?" ) ) , 0 , $HSETTINGS )
			If $MSG = 6 Then
				ShellExecute ( "https://www.centbrowser.com/" )
			EndIf
			$ISUPDATING = 0
		ElseIf $BROWSERTYPE = "Firefox" Then
			$MSG = MsgBox ( 32 + 4 , "MyBrowser" , StringFormat ( LANG ( "GUI" , "openfirefoxdownload" , "Do you want to open the Firefox web download link?" ) ) , 0 , $HSETTINGS )
			If $MSG = 6 Then
				ShellExecute ( "https://www.mozilla.org/firefox/new/" )
			EndIf
			$ISUPDATING = 0
		Else
			AdlibRegister ( "GUI_CheckChromeUpdate" , 10 )
		EndIf
	ElseIf MsgBox ( 292 , "MyBrowser" , LANG ( "GUI" , "ConfirmUpdate" , "Are you sure you want to cancel the update?" ) , 0 , $HSETTINGS ) = 6 Then
		$ISUPDATING = 0
	EndIf
EndFunc
Func GUI_SELECTCACHEDIR ( )
	Local $SCACHEDIR = FileSelectFolder ( LANG ( "GUI" , "ChooseCacheDir" , "Choose cache folder" ) , "" , 1 + 4 , FULLPATH ( $USERDATADIR ) & "\Default" , $HSETTINGS )
	If $SCACHEDIR <> "" Then
		$CACHEDIR = RELATIVEPATH ( $SCACHEDIR )
		GUICtrlSetData ( $HCACHEDIR , $CACHEDIR )
	EndIf
EndFunc
Func GUI_CHECKCHROMEUPDATE ( )
	AdlibUnRegister ( "GUI_CheckChromeUpdate" )
	$CHROMEPATH = GUICtrlRead ( $HCHROMEPATH )
	$CHANNEL = GUICtrlRead ( $HCHANNEL )
	$DOWNLOADTHREADS = GUICtrlRead ( $HDOWNLOADTHREADS )
	GUI_SETPROXY ( )
	GUICtrlSetData ( $HCHECKUPDATE , LANG ( "GUI" , "CancelUpdate" , "Cancel update" ) )
	GUICtrlSetState ( $HSETTINGSOK , $GUI_DISABLE )
	GUICtrlSetState ( $HSETTINGSAPPLY , $GUI_DISABLE )
	If $SELECTEDURL Then
		Local $STRURL = $SELECTEDURL
		$SELECTEDURL = ""
		UPDATECHROME ( $CHROMEPATH , $CHANNEL , $STRURL )
	Else
		UPDATECHROME ( $CHROMEPATH , $CHANNEL )
	EndIf
EndFunc
Func UPDATECHROME ( $CHROMEPATH , $CHANNEL , $STRURL = "" )
	$CHROMEPATH = FULLPATH ( $CHROMEPATH )
	SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
	If CHROMEISUPDATING ( $CHROMEDIR ) Then
		If IsHWnd ( $HSETTINGS ) Then
			_PROMPT ( 64 , LANG ( "Update" , "UpdateInProgress" , "Browser update is in progress!" ) , 1 )
		EndIf
		ENDUPDATE ( )
		Return
	EndIf
	If $PROXYTYPE = "SYSTEM" Then
		GETIEPROXY ( $PROXYSEVER , $PROXYPORT )
	EndIf
	$ISUPDATING = 1
	Local $MSG , $ERROR , $RESPONSETIMER , $ADLINFO [ 6 ]
	If Not $LATESTCHROMEVER Then
		Do
			$LATESTCHROMEVER = ""
			$LATESTCHROMEURLS = ""
			$ERROR = ""
			_SETVAR ( "DLInfo" , "|||||" )
			$RESPONSETIMER = _NOWCALC ( )
			_SETVAR ( "ResponseTimer" , $RESPONSETIMER )
			If $PROXYTYPE = "SYSTEM" Then
				$ITHREADPID = _STARTTHREAD ( @ScriptFullPath , $GET_LATEST_CHROME_VER , $PLATFORM , $BROWSERTYPE , $CHANNEL , $X86 , $INIFILE , "SYSTEM" )
			ElseIf $PROXYTYPE = "DIRECT" Or Not $PROXYSEVER Then
				$ITHREADPID = _STARTTHREAD ( @ScriptFullPath , $GET_LATEST_CHROME_VER , $PLATFORM , $BROWSERTYPE , $CHANNEL , $X86 , $INIFILE )
			Else
				$ITHREADPID = _STARTTHREAD ( @ScriptFullPath , $GET_LATEST_CHROME_VER , $PLATFORM , $BROWSERTYPE , $CHANNEL , $X86 , $INIFILE , "HTTP:" & $PROXYSEVER & ":" & $PROXYPORT )
			EndIf
			While 1
				$RESPONSETIMER = _GETVAR ( "ResponseTimer" )
				$ADLINFO = StringSplit ( _GETVAR ( "DLInfo" ) , "|" , 2 )
				; Indexing past the end is a hard error; DLInfo is written by another
				; thread and can be short for a tick.
				If UBound ( $ADLINFO ) < 6 Then ContinueLoop
				; Indexing past the end is a hard error, and DLInfo is written by another
				; thread: it can be short for a tick.
				If UBound ( $ADLINFO ) < 6 Then ContinueLoop
				If IsHWnd ( $HSETTINGS ) Then
					_SETSTATUS ( $ADLINFO [ 5 ] )
					If $ADLINFO [ 2 ] Then ExitLoop
				EndIf
				If Not ProcessExists ( $ITHREADPID ) Or _DATEDIFF ( "s" , $RESPONSETIMER , _NOWCALC ( ) ) > 30 Then
					$ERROR = LANG ( "Update" , "NoResponse" , "Process no response" )
					ExitLoop
				EndIf
				If Not $ISUPDATING Then
					ExitLoop 2
				EndIf
				Sleep ( 100 )
			WEnd
			_KILLTHREAD ( $ITHREADPID )
			If $ADLINFO [ 3 ] Then
				$LATESTCHROMEVER = $ADLINFO [ 0 ]
				$LATESTCHROMEURLS = $ADLINFO [ 1 ]
			Else
				If $ADLINFO [ 4 ] Then
					$ERROR = $ADLINFO [ 5 ]
				EndIf
				_LOG ( "update info failed: browser=" & $BROWSERTYPE & " channel=" & $CHANNEL & " platform=" & $PLATFORM & " x86=" & $X86 & " proxy=" & $PROXYTYPE & " detail=" & $ERROR )
				If IsHWnd ( $HSETTINGS ) Then
					_SETSTATUS ( LANG ( "GUI" , "GetUpdateInfoFailed" , "Get Browser update info failed" ) & " " & $ERROR )
				EndIf
			EndIf
			If Not $LATESTCHROMEVER Then
				If Not IsHWnd ( $HSETTINGS ) Then ExitLoop
				$MSG = _SHOWERROR ( LANG ( "GUI" , "GetUpdateInfoFailed" , "Get Browser update info failed" ) & "！" & @CRLF & $ERROR & @CRLF & @CRLF & LANG ( "GUI" , "LastKnownVersion" , "Last known version" ) & ": " & IniRead ( $INIFILE , "Settings" , "LastKnownVersion" , "-" ) , 16 + 5 )
			EndIf
		Until $LATESTCHROMEVER Or $MSG = 2
		If $LATESTCHROMEVER And IsHWnd ( $HSETTINGS ) Then
			GUICtrlSetData ( $HLATESTCHROMEVER , $LATESTCHROMEVER )
		EndIf
	EndIf
	If Not $LATESTCHROMEVER Then
		ENDUPDATE ( )
		Return
	EndIf
	$LASTCHECKUPDATE = _NOWCALC ( )
	IniWrite ( $INIFILE , "Settings" , "LastCheckUpdate" , $LASTCHECKUPDATE )
	IniWrite ( $INIFILE , "Settings" , "LastKnownVersion" , $LATESTCHROMEVER )
	_LOG ( "update check: " & $BROWSERTYPE & " / " & $CHANNEL & " latest=" & $LATESTCHROMEVER & " installed=" & $CHROMEFILEVERSION )
	$CHROMEFILEVERSION = FileGetVersion ( $CHROMEDIR & "\chrome.dll" , "FileVersion" )
	$EDGEFILEVERSION = FileGetVersion ( $CHROMEDIR & "\msedge.dll" , "FileVersion" )
	If StringInStr ( IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) , "Edge" ) Then
		If $LATESTCHROMEVER = $EDGEFILEVERSION Then
			If Not IsHWnd ( $HSETTINGS ) Then
				ENDUPDATE ( )
				Return
			EndIf
		EndIf
	Else
		If $LATESTCHROMEVER = $CHROMEFILEVERSION Then
			If Not IsHWnd ( $HSETTINGS ) Then
				ENDUPDATE ( )
				Return
			EndIf
		EndIf
	EndIf
	If Not IsHWnd ( $HSETTINGS ) Then
		If $LATESTCHROMEVER = IniRead ( $INIFILE , "Settings" , "SkippedVersion" , "" ) Then
			ENDUPDATE ( )
			Return
		EndIf
	EndIf
	Local $LANGUPDATETIPS = LANG ( "Update" , "UpdateTips" , "Browser (%s) update is available, download now?\n\nLatest version:\t%s\nYour version:\t%s  %s" )
	If StringInStr ( IniRead ( $INIFILE , "Settings" , "BrowserType" , "" ) , "Edge" ) Then
		Local $INFO = StringFormat ( $LANGUPDATETIPS , $LATESTCHROMEVER , $EDGEFILEVERSION )
	Else
		Local $INFO = StringFormat ( $LANGUPDATETIPS , $LATESTCHROMEVER , $CHROMEFILEVERSION )
	EndIf
	$MSG = 6
	If Not IsHWnd ( $HSETTINGS ) Then
		$MSG = _PROMPT ( 64 + 3 , $INFO , 6 )
	EndIf
	If $MSG = 7 Then
		; Skip this release only. It used to write UpdateInterval=-1, which turned
		; update checks off permanently - one declined prompt, no more updates ever.
		IniWrite ( $INIFILE , "Settings" , "SkippedVersion" , $LATESTCHROMEVER )
		_LOG ( "user skipped " & $LATESTCHROMEVER )
		ENDUPDATE ( )
		Return
	EndIf
	If $MSG = 2 Then
		ENDUPDATE ( )
		Return
	EndIf
	If FileExists ( $CHROMEDIR ) Then
		$CHROMEDIR = RELATIVEPATH ( $CHROMEDIR )
		If $CHROMEDIR = "." Then
			$FUGAI = _PROMPT ( 64 + 4 , $CHROMEEXE & $AND & @ScriptName & StringFormat ( LANG ( "GUI" , "fugaigengxin1" , "If set in the same directory (not recommended), the update will be overwritten. Do you want to continue?" ) ) , 7 )
			If $FUGAI <> 6 Then
				ENDUPDATE ( )
				Return
			EndIf
		Else
			$FUGAI = _PROMPT ( 64 + 3 , StringFormat ( LANG ( "GUI" , "fugaigengxin2" , "Overwrite updates? \n\n [Yes]: Overwrite updates immediately\n [No]: Update after deleting the original program directory [Danger: Please note that you back up important files]\n [Cancel]: Cancel this operation" ) ) , 6 )
			If $FUGAI = 7 Or $FUGAI = 6 Then
				If IniRead ( $INIFILE , "Settings" , "GreenChrome" , "" ) = 1 Then
					GUICtrlSetData ( $SETGC , LANG ( "GUI" , "setgcon" , "Inject GreenChrome" ) )
					GUICtrlSetTip ( $SETGC , LANG ( "GUI" , "setgconTips" , "Release and inject GreenChrome" ) )
					GUICtrlSetState ( $GCSETTING , $GUI_DISABLE )
					GUICtrlSetState ( $SETGC , $GUI_ENABLE )
					IniWrite ( $INIFILE , "Settings" , "GreenChrome" , 0 )
				EndIf
				; Close the instance this launcher started first; only then fall back to the
				; name, and say how many that was.
				If $APPPID_BROWSER And ProcessExists ( $APPPID_BROWSER ) Then ProcessClose ( $APPPID_BROWSER )
				If ProcessExists ( $CHROMEEXE ) Then
					$FUGAI2 = _PROMPT ( 64 + 1 , StringFormat ( LANG ( "GUI" , "fugaigengxin3" , "It is detected that the browser is running. Do you want to close the browser and update? \n\n[OK]: Update after closing browsing\n[Cancel]: Do not update" ) ) , 2 )
					If $FUGAI2 = 1 Then
						Local $APROCLIST = ProcessList ( $CHROMEEXE )
						_LOG ( "closing " & $APROCLIST [ 0 ] [ 0 ] & " " & $CHROMEEXE & " process(es) for the update" )
						ProcessClose ( $CHROMEEXE )
						Sleep ( 2000 )
					EndIf
					If $FUGAI2 = 2 Then
						ENDUPDATE ( )
						Return
					EndIf
				EndIf
				If $FUGAI = 7 Then
					DirRemove ( $CHROMEDIR , 1 )
				EndIf
			ElseIf $FUGAI = 2 Then
				ENDUPDATE ( )
				Return
			EndIf
		EndIf
	EndIf
	; A Chrome update needs roughly 1.5 GB free while the old build is still there.
	Local $SFREEMB = DriveSpaceFree ( $CHROMEDIR )
	If $SFREEMB > 0 And $SFREEMB < 2048 Then
		If _PROMPT ( 64 + 4 , LANG ( "Update" , "LowDiskSpace" , "Less than 2 GB of free disk space. The update may fail. Continue anyway?" ) , 7 ) <> 6 Then
			ENDUPDATE ( )
			Return
		EndIf
	EndIf
	Local $UPDATED , $URLS , $ICANCEL
	Local $LANGDOWNLOADINGCHROME = LANG ( "Update" , "DownloadingChrome" , "Downloading" )
	$ISUPDATING = $LATESTCHROMEURLS
	$TEMPDIR = @ScriptDir & "\Temp\~update"
	Local $LOCALFILE = $TEMPDIR & "\installer.exe"
	; A partial download belongs to one version. Resuming it against a newer one
	; produces an archive that fails the integrity test for no visible reason.
	Local $SRESUMEVER = IniRead ( $INIFILE , "Settings" , "ResumeVersion" , "" )
	If $SRESUMEVER <> $LATESTCHROMEVER Then
		If FileExists ( $LOCALFILE ) Then
			_LOG ( "discarding a partial download for " & $SRESUMEVER & ", now fetching " & $LATESTCHROMEVER )
			FileDelete ( $LOCALFILE )
		EndIf
		IniWrite ( $INIFILE , "Settings" , "ResumeVersion" , $LATESTCHROMEVER )
	EndIf
	If Not FileExists ( $TEMPDIR ) Then
		DirCreate ( $TEMPDIR )
	EndIf
	If IsHWnd ( $HSETTINGS ) Then
		_SETSTATUS ( $LANGDOWNLOADINGCHROME & " ..." )
	ElseIf Not @TrayIconVisible Then
		TraySetState ( 1 )
		TraySetClick ( 8 )
		TraySetToolTip ( "MyBrowser" )
		TraySetOnEvent ( $TRAY_EVENT_PRIMARYDOWN , "TrayTipProgress" )
		$ICANCEL = TrayCreateItem ( LANG ( "Update" , "CancelUpdate" , "Cancel update" ) & " ..." )
		TrayItemSetOnEvent ( - 1 , "CancelUpdate" )
		TrayTip ( "MyBrowser" , StringFormat ( "%s ...\n%s" , $LANGDOWNLOADINGCHROME , LANG ( "Update" , "DownloadChromeTips" , "Click to view downloading progress" ) ) , 10 , 1 )
	EndIf
	Local $RESUMEDOWNLOAD = 0 , $ERROR , $ERRORMSG , $IRESUMETRIES = 0
	If $STRURL Then
		$URLS = $STRURL
	Else
		$URLS = $LATESTCHROMEURLS
	EndIf
	While 1
		_SETVAR ( "ResponseTimer" , _NOWCALC ( ) )
		_SETVAR ( "DLInfo" , StringFormat ( "|||||%s ..." , $LANGDOWNLOADINGCHROME ) )
		If Not $ISUPDATING Then
			ExitLoop
		EndIf
		If $RESUMEDOWNLOAD Then
			_SETVAR ( "ResumeDownload" , 1 )
			If IsHWnd ( $HSETTINGS ) Then
				_SETSTATUS ( LANG ( "Update" , "RestoringDownload" , "Restoring download" ) & " ..." )
			EndIf
		Else
			If $PROXYTYPE = "SYSTEM" Then
				$ITHREADPID = _STARTTHREAD ( @ScriptFullPath , "download_chrome" , $URLS , $LOCALFILE , $DOWNLOADTHREADS , $INIFILE , "SYSTEM" )
			ElseIf $PROXYTYPE = "DIRECT" Or Not $PROXYSEVER Then
				$ITHREADPID = _STARTTHREAD ( @ScriptFullPath , "download_chrome" , $URLS , $LOCALFILE , $DOWNLOADTHREADS , $INIFILE )
			Else
				$ITHREADPID = _STARTTHREAD ( @ScriptFullPath , "download_chrome" , $URLS , $LOCALFILE , $DOWNLOADTHREADS , $INIFILE , "HTTP:" & $PROXYSEVER & ":" & $PROXYPORT )
			EndIf
			IniWrite ( $TEMPDIR & "\Update.ini" , "general" , "pid" , $ITHREADPID )
			IniWrite ( $TEMPDIR & "\Update.ini" , "general" , "exe" , StringRegExpReplace ( @AutoItExe , ".*\\" , "" ) )
			IniWrite ( $TEMPDIR & "\Update.ini" , "general" , "latest" , $LATESTCHROMEVER )
			IniWrite ( $TEMPDIR & "\Update.ini" , "general" , "url" , $URLS )
		EndIf
		Local $ADLINFO [ 6 ]
		While 1
			$ADLINFO = StringSplit ( _GETVAR ( "DLInfo" ) , "|" , 2 )
			; Indexing past the end is a hard error; DLInfo is written by another
			; thread and can be short for a tick.
			If UBound ( $ADLINFO ) < 6 Then ContinueLoop
			If IsHWnd ( $HSETTINGS ) Then
				_SETSTATUS ( $ADLINFO [ 5 ] )
			ElseIf $TRAYTIPPROGRESS Or TRAYTIPEXISTS ( $LANGDOWNLOADINGCHROME ) Then
				$TIPS = StringRegExpReplace ( $ADLINFO [ 5 ] , "\.\.\. *" , "..." & @CRLF )
				TrayTip ( "MyBrowser" , $TIPS , 10 , 1 )
				$TRAYTIPPROGRESS = 0
			EndIf
			$PROG = StringRegExp ( _GETVAR ( "DLInfo" ) , ".*\s(.*?)%" , 3 )
			If Not @error Then GUICtrlSetData ( $HPROGRESS1 , $PROG [ 0 ] + 1 )
			If $ADLINFO [ 2 ] Then ExitLoop
			If Not ProcessExists ( $ITHREADPID ) Or _DATEDIFF ( "s" , _GETVAR ( "ResponseTimer" ) , _NOWCALC ( ) ) > 30 Then
				$ERROR = LANG ( "Update" , "NoResponse" , "Process no response" )
				ExitLoop
			EndIf
			If Not $ISUPDATING Then
				ExitLoop 2
			EndIf
			Sleep ( 100 )
		WEnd
		If $ADLINFO [ 2 ] And $ADLINFO [ 3 ] Then
			FileSetAttrib ( $LOCALFILE , "+A" )
			$UPDATED = INSTALLCHROME ( )
			ExitLoop
		EndIf
		If $ADLINFO [ 4 ] Then
			$ERROR = $ADLINFO [ 5 ]
		EndIf
		If $ADLINFO [ 4 ] = 10 Then
			; A8: a partial file the server no longer accepts (HTTP 416) would retry forever.
			$IRESUMETRIES += 1
			If $IRESUMETRIES > 2 Then
				_LOG ( "resume failed twice, discarding the partial download" )
				If FileExists ( $LOCALFILE ) Then FileDelete ( $LOCALFILE )
				$RESUMEDOWNLOAD = 0
			Else
				$RESUMEDOWNLOAD = 1
			EndIf
		Else
			$RESUMEDOWNLOAD = 0
			_KILLTHREAD ( $ITHREADPID )
		EndIf
		Local $LANGDOWNLOADFAILED = LANG ( "Update" , "DownloadFailed" , "Download Browser failed" )
		If IsHWnd ( $HSETTINGS ) Then
			_SETSTATUS ( $LANGDOWNLOADFAILED & " " & $ERROR )
		EndIf
		$MSG = _SHOWERROR ( $LANGDOWNLOADFAILED & "！" & @CRLF & $ERROR , 16 + 5 )
		If $MSG <> 4 Then ExitLoop
	WEnd
	If @TrayIconVisible Then
		TrayItemDelete ( $ICANCEL )
		TraySetState ( 2 )
	EndIf
	ENDUPDATE ( )
	Return $UPDATED
EndFunc
Func CANCELUPDATE ( )
	Local $MSG = MsgBox ( 292 , "MyBrowser" , LANG ( "Update" , "CancelUpdateConfirm" , "Browser update is in progress, are you sure you want to cancel the update?" ) )
	If $MSG = 6 Then
		$ISUPDATING = 0
	EndIf
EndFunc
Func _HASPARAM ( $SFLAG )
	Local $I
	For $I = 1 To $CMDLINE [ 0 ]
		If $CMDLINE [ $I ] = $SFLAG Then Return 1
	Next
	Return 0
EndFunc
Func _DOC ( $SNAME , $BOK , $SDETAIL = "" )
	; AutoIt has no nested functions, so the helper lives beside its caller.
	Local $SVERDICT = "FAIL"
	If $BOK Then $SVERDICT = "PASS"
	Return StringFormat ( "%-28s %s  %s" , $SNAME , $SVERDICT , $SDETAIL )
EndFunc

Func _DOCRULE ( )
	Local $SR = ""
	Local $I
	For $I = 1 To 60
		$SR &= "-"
	Next
	Return $SR
EndFunc

Func _DOCTOR ( )
	; Every local precondition of an install, checked in seconds. No download.
	; A report the user can send instead of waiting for a 200 MB failure.
	Local $SLINES = ""
	Local $IFAIL = 0
	Local $SREPORT = @ScriptDir & "\MyBrowser.doctor.txt"

	$SLINES &= "MyBrowser doctor" & @CRLF
	Local $SARCH = "x86"
	If @AutoItX64 Then $SARCH = "x64"
	$SLINES &= "version " & $APPVERSION & "  ·  " & @OSVersion & " " & @OSBuild & "  ·  " & $SARCH & @CRLF
	$SLINES &= _DOCRULE ( ) & @CRLF

	; 1. the folder the app lives in
	Local $SCANWRITE = @ScriptDir & "\~doctor.tmp"
	Local $HCAN = FileOpen ( $SCANWRITE , 2 )
	If $HCAN <> - 1 Then
		FileWrite ( $HCAN , "x" )
		FileClose ( $HCAN )
		FileDelete ( $SCANWRITE )
		$SLINES &= _DOC ( "write to the app folder" , 1 , @ScriptDir ) & @CRLF
	Else
		$SLINES &= _DOC ( "write to the app folder" , 0 , "read-only? " & @ScriptDir ) & @CRLF
		$IFAIL += 1
	EndIf

	; 2. the log
	Local $SLOGTEST = @ScriptDir & "\MyBrowser.log"
	Local $HLOG = FileOpen ( $SLOGTEST , 1 )
	If $HLOG <> - 1 Then
		FileWriteLine ( $HLOG , "doctor: log writable" )
		FileClose ( $HLOG )
		$SLINES &= _DOC ( "write the log" , 1 , $SLOGTEST ) & @CRLF
	Else
		$SLINES &= _DOC ( "write the log" , 0 , "cannot open " & $SLOGTEST ) & @CRLF
		$IFAIL += 1
	EndIf

	; 3. the staging folder an install creates
	Local $SSTAGE = @ScriptDir & "\App\~update"
	If DirCreate ( $SSTAGE ) Or FileExists ( $SSTAGE ) Then
		Local $HT = FileOpen ( $SSTAGE & "\probe.tmp" , 2 )
		If $HT <> - 1 Then
			FileWrite ( $HT , "x" )
			FileClose ( $HT )
			FileDelete ( $SSTAGE & "\probe.tmp" )
			$SLINES &= _DOC ( "create App\~update" , 1 , $SSTAGE ) & @CRLF
		Else
			$SLINES &= _DOC ( "create App\~update" , 0 , "folder exists but is not writable" ) & @CRLF
			$IFAIL += 1
		EndIf
	Else
		$SLINES &= _DOC ( "create App\~update" , 0 , "cannot create " & $SSTAGE ) & @CRLF
		$IFAIL += 1
	EndIf

	; 4. the bundled unpacker actually runs
	Local $S7Z = $SSTAGE & "\7z.exe"
	FileInstall ( "7z.exe" , $S7Z , 1 )
	FileInstall ( "7z.dll" , $SSTAGE & "\7z.dll" , 1 )
	If FileExists ( $S7Z ) Then
		Local $IEXIT = RunWait ( '"' & $S7Z & '" i' , $SSTAGE , @SW_HIDE )
		If $IEXIT = 0 Then
			$SLINES &= _DOC ( "run the bundled 7-Zip" , 1 , "exit 0" ) & @CRLF
		Else
			$SLINES &= _DOC ( "run the bundled 7-Zip" , 0 , "exit " & $IEXIT & " (antivirus? block?)" ) & @CRLF
			$IFAIL += 1
		EndIf
	Else
		$SLINES &= _DOC ( "run the bundled 7-Zip" , 0 , "FileInstall did not place 7z.exe" ) & @CRLF
		$IFAIL += 1
	EndIf

	; 5. the configuration an install needs
	Local $ACHECK [ 3 ] [ 2 ] = [ _
		[ "Platform" , $PLATFORM ] , _
		[ "BrowserType" , $BROWSERTYPE ] , _
		[ "ChromePath" , $CHROMEPATH ] ]
	Local $I
	For $I = 0 To 2
		If $ACHECK [ $I ] [ 1 ] = "" Then
			$SLINES &= _DOC ( "setting: " & $ACHECK [ $I ] [ 0 ] , 0 , "empty in MyBrowser.ini" ) & @CRLF
			$IFAIL += 1
		Else
			$SLINES &= _DOC ( "setting: " & $ACHECK [ $I ] [ 0 ] , 1 , $ACHECK [ $I ] [ 1 ] ) & @CRLF
		EndIf
	Next

	; 6. free space
	Local $IFREE = DriveSpaceFree ( @ScriptDir )
	If $IFREE >= 2048 Then
		$SLINES &= _DOC ( "free space" , 1 , $IFREE & " MB" ) & @CRLF
	Else
		$SLINES &= _DOC ( "free space" , 0 , $IFREE & " MB, an install needs about 2048" ) & @CRLF
		$IFAIL += 1
	EndIf

	$SLINES &= _DOCRULE ( ) & @CRLF
	If $IFAIL = 0 Then
		$SLINES &= "every local check passed" & @CRLF
	Else
		$SLINES &= $IFAIL & " check(s) failed" & @CRLF
	EndIf
	Local $HREP = FileOpen ( $SREPORT , 2 )
	If $HREP <> - 1 Then
		FileWrite ( $HREP , $SLINES )
		FileClose ( $HREP )
	EndIf
	If $IFAIL = 0 Then
		_LOG ( "doctor: all checks passed" )
	Else
		_LOG ( "doctor: " & $IFAIL & " check(s) failed" )
	EndIf
	If $IFAIL = 0 Then Return 0
	Return 1
EndFunc

Func _SELFTEST ( )
	; Probes each wired source in a child process, exactly as the updater does, and kills
	; it after 20 s. An in-process probe can block forever; a child cannot.
	Local $ABROWSER [ 9 ] [ 3 ] = [ _
		[ "Chrome" , "Stable" , 1 ] , _
		[ "Chromium" , "" , 1 ] , _
		[ "Brave" , "Release" , 1 ] , _
		[ "Firefox" , "Release" , 1 ] , _
		[ "Vivaldi" , "" , 1 ] , _
		[ "Edge" , "Stable" , 0 ] , _
		[ "Cent" , "" , 0 ] , _
		[ "Supermium" , "" , 0 ] , _
		[ "Cromite" , "" , 0 ] ]
	Local $I , $SINFO , $AINFO , $SLINES = "" , $IFAIL = 0 , $IPID , $ITICKS
	; I3: Settings\SelfTestProxy lets CI point every probe at a dead endpoint.
	Local $STESTPROXY = IniRead ( $INIFILE , "Settings" , "SelfTestProxy" , "" )
	Local $HREP = FileOpen ( @ScriptDir & "\MyBrowser.selftest.txt" , 2 )
	For $I = 0 To UBound ( $ABROWSER ) - 1
		If $HREP <> - 1 Then
			FileWrite ( $HREP , "PROBE " & $ABROWSER [ $I ] [ 0 ] & @CRLF )
			FileFlush ( $HREP )
		EndIf
		_SETVAR ( "DLInfo" , "" )
		$IPID = _STARTTHREAD ( @ScriptFullPath , "GET_LATEST_CHROME_VER" , "win" , $ABROWSER [ $I ] [ 0 ] , $ABROWSER [ $I ] [ 1 ] , 0 , "MyBrowser.ini" , $STESTPROXY )
		$ITICKS = 0
		While 1
			Sleep ( 200 )
			$SINFO = _GETVAR ( "DLInfo" )
			$AINFO = StringSplit ( $SINFO , "|" , 2 )
			If UBound ( $AINFO ) >= 3 And $AINFO [ 2 ] = "1" Then ExitLoop
			If Not ProcessExists ( $IPID ) Then ExitLoop
			$ITICKS += 1
			If $ITICKS > 100 Then
				_KILLTHREAD ( $IPID )
				$SINFO = "|||||timeout after 20s"
				ExitLoop
			EndIf
		WEnd
		If ProcessExists ( $IPID ) Then _KILLTHREAD ( $IPID )
		$AINFO = StringSplit ( $SINFO , "|" , 2 )
		If UBound ( $AINFO ) >= 3 And $AINFO [ 0 ] <> "" Then
			$SLINES &= "PASS  " & $ABROWSER [ $I ] [ 0 ] & "  " & $AINFO [ 0 ] & "  " & StringLeft ( $AINFO [ 1 ] , 250 ) & @CRLF
		ElseIf $ABROWSER [ $I ] [ 2 ] = 1 Then
			$IFAIL += 1
			$SLINES &= "FAIL  " & $ABROWSER [ $I ] [ 0 ] & "  " & StringReplace ( $SINFO , "|" , " " ) & @CRLF
		Else
			$SLINES &= "INFO  " & $ABROWSER [ $I ] [ 0 ] & "  not required: " & StringReplace ( $SINFO , "|" , " " ) & @CRLF
		EndIf
	Next
	If $HREP <> - 1 Then
		FileWrite ( $HREP , $SLINES )
		FileClose ( $HREP )
	EndIf
	Return $IFAIL
EndFunc
Func _SHA256FILE ( $SFILE )
	; A9: certutil ships with Windows; no external dependency and no hash code to maintain.
	Local $SOUT = $SFILE & ".sha256.txt"
	FileDelete ( $SOUT )
	RunWait ( @ComSpec & ' /c certutil -hashfile "' & $SFILE & '" SHA256 > "' & $SOUT & '" 2>&1' , "" , @SW_HIDE )
	If Not FileExists ( $SOUT ) Then Return ""
	Local $SLINES = FileRead ( $SOUT )
	FileDelete ( $SOUT )
	Local $AM = StringRegExp ( $SLINES , '(?m)^\s*([0-9a-fA-F]{64})\s*$' , 1 )
	If Not @error Then Return StringLower ( $AM [ 0 ] )
	Local $AM2 = StringRegExp ( $SLINES , '(?m)^\s*([0-9a-fA-F]{2}(?:\s+[0-9a-fA-F]{2}){31})\s*$' , 1 )
	If Not @error Then Return StringLower ( StringReplace ( $AM2 [ 0 ] , " " , "" ) )
	Return ""
EndFunc
Func _LOOKUPFAIL ( $SSTAGE , $IERR = - 1 )
	; The dialog says "no response"; this says which stage failed and why.
	; The code must be captured at the failing call: anything else clears it.
	If $IERR = - 1 Then $IERR = _WINAPI_GETLASTERROR ( )
	Local $SWHY = "unknown"
	Switch $IERR
	Case 12007
		$SWHY = "name not resolved"
	Case 12029
		$SWHY = "cannot connect"
	Case 12002
		$SWHY = "timed out"
	Case 12175
		$SWHY = "TLS/SSL handshake failed"
	Case 12037
		$SWHY = "certificate date invalid"
	Case 12169 , 12170
		$SWHY = "certificate invalid"
	Case 12057
		$SWHY = "certificate revoked"
	EndSwitch
	$SLOOKUPERR = $SSTAGE & ": win32 " & $IERR & " (" & $SWHY & ")"
	_LOG ( "lookup failed at " & $SLOOKUPERR )
EndFunc
Func _PROMPT ( $IFLAGS , $SMSG , $ICLIANSWER )
	; F1: with /update there is nobody to click, so the documented default applies.
	If $CLIMODE Then
		_LOG ( "cli prompt auto-answered " & $ICLIANSWER & ": " & StringLeft ( $SMSG , 120 ) )
		Return $ICLIANSWER
	EndIf
	Return MsgBox ( $IFLAGS , "MyBrowser" , $SMSG )
EndFunc
Func _SHOWERROR ( $SMSG , $IFLAGS = 16 )
	; E5: a failure dialog the user can paste straight into a bug report. The message and
	; the tail of the log go to the clipboard; the dialog says so.
	Local $SDETAIL = $SMSG
	Local $SLOGFILE = @ScriptDir & "\MyBrowser.log"
	If FileExists ( $SLOGFILE ) Then
		Local $HLOG = FileOpen ( $SLOGFILE , 0 )
		If $HLOG <> - 1 Then
			Local $SALL = FileRead ( $HLOG )
			FileClose ( $HLOG )
			If StringLen ( $SALL ) > 1500 Then $SALL = StringRight ( $SALL , 1500 )
			$SDETAIL &= @CRLF & @CRLF & $SALL
		EndIf
	EndIf
	ClipPut ( $SDETAIL )
	Return MsgBox ( $IFLAGS , "MyBrowser" , $SMSG & @CRLF & @CRLF & LANG ( "GUI" , "DetailsCopied" , "Details copied to the clipboard." ) , 0 , $HSETTINGS )
EndFunc
Func _LOG ( $SMSG )
	; Append-only support log next to the exe. Never let logging break an update.
	Local $SLOGFILE = @ScriptDir & "\MyBrowser.log"
	If FileExists ( $SLOGFILE ) Then
		If FileGetSize ( $SLOGFILE ) > 262144 Then FileDelete ( $SLOGFILE )
	EndIf
	Local $H = FileOpen ( $SLOGFILE , 1 )
	If $H = - 1 Then
		; If the log cannot be opened the story stops without saying so. Fall back to a
		; second file rather than losing the next line.
		$SLOGFILE = @ScriptDir & "\MyBrowser.2.log"
		$H = FileOpen ( $SLOGFILE , 1 )
		If $H = - 1 Then Return 0
	EndIf
	FileWriteLine ( $H , @YEAR & "-" & @MON & "-" & @MDAY & " " & @HOUR & ":" & @MIN & ":" & @SEC & "  " & $SMSG )
	FileClose ( $H )
	Return 1
EndFunc
Func _UNZIPWITHWINDOWS ( $SZIP , $SDEST )
	; Explorer can unzip a .zip without 7-Zip. Some machines block the bundled 7z.exe
	; outright - antivirus quarantine is the usual reason - and this path still works.
	Local $OSHELL = ObjCreate ( "Shell.Application" )
	If Not IsObj ( $OSHELL ) Then
		_LOG ( "unzip fallback: Shell.Application is not available" )
		Return 0
	EndIf
	Local $OSRC = $OSHELL.NameSpace ( $SZIP )
	If Not IsObj ( $OSRC ) Then
		_LOG ( "unzip fallback: cannot open " & $SZIP )
		Return 0
	EndIf
	Local $ODST = $OSHELL.NameSpace ( $SDEST )
	If Not IsObj ( $ODST ) Then
		_LOG ( "unzip fallback: cannot open " & $SDEST )
		Return 0
	EndIf
	; 4 no progress box, 16 yes to all, 512 no directory confirm, 1024 quiet on error
	$ODST.CopyHere ( $OSRC.Items ( ) , 4 + 16 + 512 + 1024 )
	; CopyHere is asynchronous: wait for the archive to stop growing.
	Local $IWAIT = 0
	While $IWAIT < 120
		Sleep ( 500 )
		$IWAIT += 1
		If $OSRC.Items ( ).Count = 0 Then ExitLoop
		If FileExists ( $SDEST & "\chrome.exe" ) Then ExitLoop
		Local $AHIT = _ZIPBROWSERDIR ( $SDEST , "chrome.exe" )
		If $AHIT <> "" Then ExitLoop
	WEnd
	_LOG ( "unzip fallback finished after " & $IWAIT & " half-seconds" )
	Return 1
EndFunc
Func _FINDBROWSEREXE ( $SDIR , $SEXE , $IDEPTH = 3 )
	; Returns the relative folder holding $SEXE, searching down to $IDEPTH levels.
	; Vendors nest differently - chrome-win64\, Brave\Application\, Bin\ - and a
	; one-level guess is what turned a good extraction into "unsupported".
	If $IDEPTH < 1 Then Return ""
	Local $H = FileFindFirstFile ( $SDIR & "\*.*" )
	If $H = - 1 Then Return ""
	Local $SN , $SSUB , $SFOUND
	While 1
		$SN = FileFindNextFile ( $H )
		If @error Then ExitLoop
		If $SN = "." Or $SN = ".." Then ContinueLoop
		If Not StringInStr ( FileGetAttrib ( $SDIR & "\" & $SN ) , "D" ) Then ContinueLoop
		If FileExists ( $SDIR & "\" & $SN & "\" & $SEXE ) Then
			FileClose ( $H )
			Return $SN
		EndIf
		$SSUB = _FINDBROWSEREXE ( $SDIR & "\" & $SN , $SEXE , $IDEPTH - 1 )
		If $SSUB <> "" Then
			FileClose ( $H )
			Return $SN & "\" & $SSUB
		EndIf
	WEnd
	FileClose ( $H )
	Return ""
EndFunc
Func _ZIPBROWSERDIR ( $SDIR , $SEXE )
	; Returns the single subfolder of $SDIR that holds $SEXE, or "" if there is none.
	Local $H = FileFindFirstFile ( $SDIR & "\*.*" )
	If $H = - 1 Then Return ""
	Local $SN
	While 1
		$SN = FileFindNextFile ( $H )
		If @error Then ExitLoop
		If $SN = "." Or $SN = ".." Then ContinueLoop
		If StringInStr ( FileGetAttrib ( $SDIR & "\" & $SN ) , "D" ) And FileExists ( $SDIR & "\" & $SN & "\" & $SEXE ) Then
			FileClose ( $H )
			Return $SN
		EndIf
	WEnd
	FileClose ( $H )
	Return ""
EndFunc
Func _MOVETEMPCONTENTS ( $SSRC , $SDST )
	; Moves every file and folder from $SSRC into $SDST, leaving the download tools behind.
	Local $H = FileFindFirstFile ( $SSRC & "\*.*" )
	If $H = - 1 Then Return 0
	Local $SN
	While 1
		$SN = FileFindNextFile ( $H )
		If @error Then ExitLoop
		If $SN = "." Or $SN = ".." Then ContinueLoop
		If $SN = "installer.exe" Or $SN = "7z.exe" Or $SN = "7z.dll" Or $SN = "Update.ini" Then ContinueLoop
		If StringInStr ( FileGetAttrib ( $SSRC & "\" & $SN ) , "D" ) Then
			DirMove ( $SSRC & "\" & $SN , $SDST & "\" & $SN , 1 )
		Else
			FileMove ( $SSRC & "\" & $SN , $SDST & "\" & $SN , 9 )
		EndIf
	WEnd
	FileClose ( $H )
	Return 1
EndFunc
Func _MOZILLA_FIREFOX_VER ( $HHTTPOPEN , $CHANNEL )
	; InetRead, not the inlined WinHTTP UDF: Mozilla answers with chunked encoding and the
	; bundled reader never returns on it. This call used to hang the version lookup.
	Local $SKEY = "LATEST_FIREFOX_VERSION"
	If $CHANNEL = "ESR" Then $SKEY = "FIREFOX_ESR"
	If $CHANNEL = "Beta" Then $SKEY = "LATEST_FIREFOX_DEVEL_VERSION"
	If $CHANNEL = "Dev" Then $SKEY = "LATEST_FIREFOX_DEVEL_VERSION"
	If $CHANNEL = "Nightly" Then $SKEY = "FIREFOX_NIGHTLY"
	Local $SBODY = BinaryToString ( InetRead ( "https://product-details.mozilla.org/1.0/firefox_versions.json" , 1 ) , 4 )
	If $SBODY = "" Then Return ""
	Local $AM = StringRegExp ( $SBODY , '"' & $SKEY & '"\s*:\s*"([^"]+)"' , 1 )
	If @error Then Return ""
	Return StringRegExpReplace ( $AM [ 0 ] , "(?i)(esr|a1|b\d+)$" , "" )
EndFunc
Func _BRAVE_GITHUB_LATEST ( $HHTTPOPEN , $NEED_X86 )
	; Brave publishes portable ZIPs per release; read the newest one from the GitHub API.
	Local $SPLAT = "x64"
	If $NEED_X86 Then $SPLAT = "ia32"
	; A6: GitHub allows 60 unauthenticated requests per hour per IP, and a shared
	; connection exhausts that quickly. One lookup a day is enough.
	Local $SCACHEKEY = "BraveCache_" & $SPLAT
	Local $SCACHED = IniRead ( $INIFILE , "Cache" , $SCACHEKEY , "" )
	If $SCACHED <> "" Then
		Local $SCACHEDAT = IniRead ( $INIFILE , "Cache" , $SCACHEKEY & "_at" , "" )
		If $SCACHEDAT <> "" Then
			If _DATEDIFF ( "s" , $SCACHEDAT , _NOWCALC ( ) ) < 86400 Then Return $SCACHED
		EndIf
	EndIf
	Local $HCONNECT = _WINHTTPCONNECT ( $HHTTPOPEN , "api.github.com" )
	If @error Then Return ""
	Local $SBODY = _WINHTTPSIMPLESSLREQUEST ( $HCONNECT , "GET" , "/repos/brave/brave-browser/releases/latest" , Default , Default , "User-Agent: MyBrowser" )
	Local $IERR = @error
	_WINHTTPCLOSEHANDLE ( $HCONNECT )
	If $IERR Or $SBODY = "" Then
		_LOOKUPFAIL ( "feed request" )
		Return ""
	EndIf
	Local $AM = StringRegExp ( $SBODY , '"name"\s*:\s*"(brave-v([\d.]+)-win32-' & $SPLAT & '\.zip)"' , 1 )
	If @error Then Return ""
	Local $SRESULT = $AM [ 1 ] & "|https://github.com/brave/brave-browser/releases/download/v" & $AM [ 1 ] & "/" & $AM [ 0 ]
	IniWrite ( $INIFILE , "Cache" , $SCACHEKEY , $SRESULT )
	IniWrite ( $INIFILE , "Cache" , $SCACHEKEY & "_at" , _NOWCALC ( ) )
	Return $SRESULT
EndFunc
Func _EDGE_POST ( $HHTTPOPEN , $SPATH , $SDATA )
	; G1: the same request through WinHTTP instead of MSXML2, so it honours the proxy the
	; user configured and inherits the session timeout. The MSXML2 call was synchronous
	; with no timeout and could block the update check indefinitely.
	Local $HCONNECT = _WINHTTPCONNECT ( $HHTTPOPEN , "msedge.api.cdp.microsoft.com" )
	If @error Then Return ""
	Local $SBODY = _WINHTTPSIMPLESSLREQUEST ( $HCONNECT , "POST" , $SPATH , Default , $SDATA , "User-Agent: Microsoft Edge Update/1.3.183.29;winhttp" & @CRLF & "Content-Type: application/json" )
	Local $IERR = @error
	_WINHTTPCLOSEHANDLE ( $HCONNECT )
	If $IERR Then Return ""
	Return $SBODY
EndFunc
Func _CENT_LATEST ( $HHTTPOPEN , $NEED_X86 )
	; G3: Cent publishes the current version on its home page and serves installers from
	; a versioned static path. InetRead for the same reason as Firefox: chunked responses
	; are not safe through the inlined WinHTTP reader.
	Local $SBODY = BinaryToString ( InetRead ( "https://www.centbrowser.com/" , 1 ) , 4 )
	If $SBODY = "" Then Return ""
	Local $AVER = StringRegExp ( $SBODY , '(?i)Version:\s*([\d.]+)' , 1 )
	If @error Then Return ""
	Local $SVER = $AVER [ 0 ]
	Local $SSUFFIX = ""
	If Not $NEED_X86 Then $SSUFFIX = "_x64"
	Return $SVER & "|https://static.centbrowser.com/win_stable/" & $SVER & "/centbrowser_" & $SVER & $SSUFFIX & ".exe"
EndFunc
Func _VIVALDI_LATEST ( $HHTTPOPEN , $NEED_X86 )
	; Sparkle appcast: the newest enclosure is the full installer, deltas carry a .cab suffix.
	Local $SPATH = "/update/1.0/public/appcast.x64.xml"
	If $NEED_X86 Then $SPATH = "/update/1.0/public/appcast.xml"
	Local $HCONNECT = _WINHTTPCONNECT ( $HHTTPOPEN , "update.vivaldi.com" )
	If @error Then Return ""
	Local $SBODY = _WINHTTPSIMPLESSLREQUEST ( $HCONNECT , "GET" , $SPATH , Default , Default , "User-Agent: MyBrowser" )
	Local $IERR = @error
	_WINHTTPCLOSEHANDLE ( $HCONNECT )
	If $IERR Or $SBODY = "" Then
		_LOOKUPFAIL ( "feed request" )
		Return ""
	EndIf
	Local $AURL = StringRegExp ( $SBODY , 'url="([^"]+\.exe)"' , 1 )
	If @error Then Return ""
	Local $SVER = ""
	Local $AVER = StringRegExp ( $SBODY , 'sparkle:version="([\d.]+)"' , 1 )
	If Not @error Then $SVER = $AVER [ 0 ]
	If $SVER = "" Then
		Local $AFROMFILE = StringRegExp ( $AURL [ 0 ] , 'Vivaldi\.([\d.]+)\.exe' , 1 )
		If Not @error Then $SVER = $AFROMFILE [ 0 ]
	EndIf
	Return $SVER & "|" & $AURL [ 0 ]
EndFunc
Func _CROMITE_LATEST ( $HHTTPOPEN , $NEED_X86 )
	; Cromite publishes one Windows ZIP per release: chrome-win.zip (x64 only).
	Local $SHOST = "api.github.com"
	Local $SPATH = "/repos/uazo/cromite/releases/latest"
	If $NEED_X86 Then
		_LOG ( "cromite: no 32-bit Windows build" )
		Return ""
	EndIf
	Local $HCONNECT = _WINHTTPCONNECT ( $HHTTPOPEN , $SHOST )
	If @error Then
		_LOOKUPFAIL ( "cromite connect" )
		Return ""
	EndIf
	Local $SBODY = _WINHTTPSIMPLESSLREQUEST ( $HCONNECT , "GET" , $SPATH , Default , Default , "User-Agent: MyBrowser" )
	Local $IERR = @error
	Local $IWINERR = _WINAPI_GETLASTERROR ( )
	_WINHTTPCLOSEHANDLE ( $HCONNECT )
	If $IERR Or $SBODY = "" Then
		_LOOKUPFAIL ( "cromite release api" , $IWINERR )
		Return ""
	EndIf
	Local $STAG = ""
	Local $ATAG = StringRegExp ( $SBODY , '"tag_name"\s*:\s*"([^"]+)"' , 1 )
	If Not @error Then $STAG = $ATAG [ 0 ]
	Local $AURL = StringRegExp ( $SBODY , '"browser_download_url"\s*:\s*"([^"]*/chrome-win\.zip)"' , 1 )
	If @error Then
		_LOG ( "cromite: no chrome-win.zip in " & $STAG )
		Return ""
	EndIf
	; The tag carries a commit hash: v153.0.8010.37-11505ac -> 153.0.8010.37
	Local $AVER = StringRegExp ( $STAG , '(\d+\.\d+\.\d+\.\d+)' , 1 )
	Local $SVER = $STAG
	If Not @error Then $SVER = $AVER [ 0 ]
	Return $SVER & "|" & $AURL [ 0 ]
EndFunc
Func _SUPERMIUM_LATEST ( $HHTTPOPEN , $NEED_X86 )
	; Supermium publishes a portable ZIP per release: supermium_<build>_64_nonsetup.zip.
	; It is the current option for Windows 7 and 8.1.
	Local $SHOST = "api.github.com"
	Local $SPATH = "/repos/win32ss/supermium/releases/latest"
	Local $HCONNECT = _WINHTTPCONNECT ( $HHTTPOPEN , $SHOST )
	If @error Then
		_LOOKUPFAIL ( "supermium connect" )
		Return ""
	EndIf
	Local $SBODY = _WINHTTPSIMPLESSLREQUEST ( $HCONNECT , "GET" , $SPATH , Default , Default , "User-Agent: MyBrowser" )
	Local $IERR = @error
	Local $IWINERR = _WINAPI_GETLASTERROR ( )
	_WINHTTPCLOSEHANDLE ( $HCONNECT )
	If $IERR Or $SBODY = "" Then
		_LOOKUPFAIL ( "supermium release api" , $IWINERR )
		Return ""
	EndIf
	Local $STAG = ""
	Local $ATAG = StringRegExp ( $SBODY , '"tag_name"\s*:\s*"([^"]+)"' , 1 )
	If Not @error Then $STAG = $ATAG [ 0 ]
	Local $SSUFFIX = "_64"
	If $NEED_X86 Then $SSUFFIX = "_32"
	Local $AURL = StringRegExp ( $SBODY , '"browser_download_url"\s*:\s*"([^"]*supermium_\d+' & $SSUFFIX & '_nonsetup\.zip)"' , 1 )
	If @error Then
		_LOG ( "supermium: no " & $SSUFFIX & " nonsetup zip in " & $STAG )
		Return ""
	EndIf
	Local $SVER = StringRegExpReplace ( $STAG , "^[vV]" , "" )
	Return $SVER & "|" & $AURL [ 0 ]
EndFunc
Func _CFT_GETLATEST ( $HHTTPOPEN , $CHANNEL , $NEED_X86 )
	; Returns "version|zip_url" for the requested Chrome channel, or "" on failure.
	Local $SCH = $CHANNEL
	If $SCH = "" Then $SCH = "Stable"
	If $SCH <> "Stable" And $SCH <> "Beta" And $SCH <> "Dev" And $SCH <> "Canary" Then Return ""
	Local $SPLAT = "win64"
	If $NEED_X86 Then $SPLAT = "win32"
	Local $SHOST = "googlechromelabs.github.io"
	Local $SPATH = "/chrome-for-testing/last-known-good-versions-with-downloads.json"
	Local $HCONNECT = _WINHTTPCONNECT ( $HHTTPOPEN , $SHOST )
	If @error Then
		_LOOKUPFAIL ( "cft connect to " & $SHOST )
		Return ""
	EndIf
	Local $SBODY = _WINHTTPSIMPLESSLREQUEST ( $HCONNECT , "GET" , $SPATH , Default , Default , "User-Agent: MyBrowser" )
	Local $IERR = @error
	Local $IWINERR = _WINAPI_GETLASTERROR ( )
	_WINHTTPCLOSEHANDLE ( $HCONNECT )
	If $IERR Or $SBODY = "" Then
		; The inlined WinHTTP reader returns an empty body for some responses, chunked
		; transfer-encoding in particular. WinINet is a different stack and copes - the
		; same fallback that fixed the Firefox lookup.
		_LOG ( "cft: winhttp returned nothing (win32 " & $IWINERR & "), retrying with InetRead" )
		; InetRead uses WinINet, whose proxy comes from its own settings, so apply the
		; same choice before falling back - otherwise the retry silently goes direct.
		If StringLeft ( $SLOOKUPPROXY , 5 ) = "HTTP:" Then
			Local $AINET = StringSplit ( StringTrimLeft ( $SLOOKUPPROXY , 5 ) , ":" , 2 )
			If UBound ( $AINET ) = 2 Then HttpSetProxy ( 2 , $AINET [ 0 ] & ":" & $AINET [ 1 ] )
		ElseIf $SLOOKUPPROXY = "SYSTEM" Then
			HttpSetProxy ( 0 )
		Else
			HttpSetProxy ( 1 )
		EndIf
		$SBODY = BinaryToString ( InetRead ( "https://" & $SHOST & $SPATH , 1 ) , 4 )
		If $SBODY = "" Then
			_LOOKUPFAIL ( "cft request for " & $SPATH , $IWINERR )
			Return ""
		EndIf
		_LOG ( "cft: InetRead returned " & StringLen ( $SBODY ) & " bytes" )
	EndIf
	Local $IPOS = StringInStr ( $SBODY , '"' & $SCH & '"' )
	If Not $IPOS Then Return ""
	Local $SSUB = StringMid ( $SBODY , $IPOS , 8000 )
	Local $AVER = StringRegExp ( $SSUB , '(?s)"version"\s*:\s*"([\d.]+)"' , 1 )
	If @error Then Return ""
	Local $AURL = StringRegExp ( $SSUB , '(?s)"platform"\s*:\s*"' & $SPLAT & '"\s*,\s*"url"\s*:\s*"([^"]+)"' , 1 )
	If @error Then
		; G6: the feed answered but has no build for this architecture. Say so in the
		; log instead of failing silently into the installer fallback.
		_LOG ( "Chrome for Testing has no " & $SPLAT & " asset for " & $SCH & " " & $AVER [ 0 ] )
		Return ""
	EndIf
	Return $AVER [ 0 ] & "|" & $AURL [ 0 ]
EndFunc
Func GET_LATEST_CHROME_VER ( $PLATFORM , $BROWSERTYPE , $CHANNEL , $X86 = 0 , $INIFILE = "MyBrowser.ini" , $PROXY = "" )
	Local $I , $CFTI   ; loop counter
	Local $HOST , $URLBASE , $VAR , $LATESTVER , $LATESTURLS
	Local $HTTP = "https"
	Local $OSARCH = StringLower ( @OSArch )
	$X86 = $X86 * 1
	AdlibRegister ( "ResetTimer" , 1000 )
	Local $SPROXY
	If StringInStr ( $PROXY , "HTTP:" ) == 1 Then
		$ARR = StringSplit ( $PROXY , ":" , 2 )
		; A proxy string without a port used to index past the end of the array.
		If UBound ( $ARR ) >= 3 Then
			$PROXYSEVER = $ARR [ 1 ]
			$PROXYPORT = $ARR [ 2 ]
		EndIf
		$SPROXY = $PROXYSEVER & ":" & $PROXYPORT
	EndIf
	Local $HHTTPOPEN , $HCONNECT , $NAME , $A , $HREQUEST , $SHEADER , $ERROR
	Local $SSYSPROXY = ""
	$SLOOKUPPROXY = $PROXY
	If $PROXY = "SYSTEM" Then
		; Ask Windows what proxy it would use for a URL - this covers both a fixed
		; proxy and a PAC script, which the registry default alone does not.
		Local $SSYSSERVER = "" , $SSYSPORT = ""
		GETIEPROXY ( $SSYSSERVER , $SSYSPORT )
		If $SSYSSERVER <> "" Then $SSYSPROXY = $SSYSSERVER & ":" & $SSYSPORT
	EndIf
	If $SSYSPROXY <> "" Then
		$HHTTPOPEN = _WINHTTPOPEN ( $USERAGENT , $WINHTTP_ACCESS_TYPE_NAMED_PROXY , $SSYSPROXY , "localhost" )
	ElseIf $PROXY = "SYSTEM" Then
		$HHTTPOPEN = _WINHTTPOPEN ( $USERAGENT , $WINHTTP_ACCESS_TYPE_DEFAULT_PROXY )
	ElseIf Not $SPROXY Then
		$HHTTPOPEN = _WINHTTPOPEN ( $USERAGENT )
	Else
		$HHTTPOPEN = _WINHTTPOPEN ( $USERAGENT , $WINHTTP_ACCESS_TYPE_NAMED_PROXY , $SPROXY , "localhost" )
	EndIf
	If $PROXY = "SYSTEM" Then
		_LOG ( "proxy: system -> " & $SSYSPROXY )
	ElseIf $SPROXY <> "" Then
		_LOG ( "proxy: manual -> " & $SPROXY )
	EndIf
	_WINHTTPSETTIMEOUTS ( $HHTTPOPEN , 0 , 3000 , 3000 , 3000 )
	$LANGGETCHROMECHANCES = LANG ( "Update" , "GetChromeChances" , "Getting %s update info ... Attempts %d" )
	$LANGNOSERVERRESP = LANG ( "Update" , "NoServerResp" , "Remote server no response" )
	$LANGPARSEINFOFAILED = LANG ( "Update" , "ParseInfoFailed" , "Failed to parse info from the server" )
	$LANGUPDATEGOT = LANG ( "Update" , "UpdateGot" , "Got %s update info successfully" )
	Local $NEED_X86 , $APPID , $AP , $DATA , $MATCH
	If $X86 Or $OSARCH = "x86" Then
		$NEED_X86 = True
	EndIf
	If $BROWSERTYPE = "Firefox" Then
		If $PLATFORM = "mac" Then $OSARCH = "osx"
		If $CHANNEL = "Release" Or $CHANNEL = "" Then $AP = "firefox-latest"
		If $CHANNEL = "ESR" Then $AP = "firefox-esr-latest"
		If $CHANNEL = "Beta" Then $AP = "firefox-beta-latest"
		If $CHANNEL = "Dev" Then $AP = "firefox-devedition-latest"
		If $CHANNEL = "Nightly" Then $AP = "firefox-nightly-latest"
		If $NEED_X86 Then
			If $PLATFORM = "win" Then
				$OSARCH = "Win"
			ElseIf $PLATFORM = "linux" Then
				$OSARCH = "Linux"
				$AP = "firefox-latest"
			EndIf
		Else
			If $PLATFORM = "win" Then
				$OSARCH = "Win64"
			ElseIf $PLATFORM = "linux" Then
				$OSARCH = "Linux64"
				$AP = "firefox-latest"
			EndIf
		EndIf
		_SETVAR ( "DLInfo" , "|||||" & StringFormat ( $LANGGETCHROMECHANCES , "Firefox" , $I ) )
		$LATESTURLS = "https://download.mozilla.org/?product=" & $AP & "&" & "os=" & $OSARCH & "&" & "lang=en-US"
		; The version has to be resolved separately: without it the caller treats the
		; lookup as failed and never starts the download.
		$LATESTVER = _MOZILLA_FIREFOX_VER ( $HHTTPOPEN , $CHANNEL )
		If $LATESTVER = "" Then $LATESTVER = "latest"
		_SETVAR ( "DLInfo" , $LATESTVER & "|" & $LATESTURLS & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Firefox" ) )
	EndIf
	If $BROWSERTYPE = "Chromium" Then
		If $PLATFORM = "mac" Then $OSARCH = "Mac"
		If $PLATFORM = "android" Then $OSARCH = "Android"
		If $NEED_X86 Then
			If $PLATFORM = "win" Then
				$OSARCH = "Win"
			ElseIf $PLATFORM = "linux" Then
				$OSARCH = "Linux"
			EndIf
		Else
			If $PLATFORM = "win" Then
				$OSARCH = "Win_x64"
			ElseIf $PLATFORM = "linux" Then
				$OSARCH = "Linux_x64"
			EndIf
		EndIf
		$HOST = $HTTP & "://storage.googleapis.com"
		$URLBASE = "chromium-browser-snapshots"
		For $I = 1 To 3
			If $I > 1 Then Sleep ( 400 * ( $I - 1 ) )

			_SETVAR ( "DLInfo" , "|||||" & StringFormat ( $LANGGETCHROMECHANCES , "Chromium" , $I ) )
			$HCONNECT = _WINHTTPCONNECT ( $HHTTPOPEN , $HOST )
			$VAR = _WINHTTPSIMPLESSLREQUEST ( $HCONNECT , "GET" , $URLBASE & "/" & $OSARCH & "/LAST_CHANGE" )
			$ERROR = @error
			_WINHTTPCLOSEHANDLE ( $HCONNECT )
			If $ERROR Then
				$ERROR = $LANGNOSERVERRESP
			Else
				If StringIsDigit ( $VAR ) And $VAR > 0 Then
					$LATESTVER = $VAR
					If StringInStr ( $PLATFORM , "win" ) Then
						$LATESTURLS = $HOST & "/" & $URLBASE & "/" & $OSARCH & "/" & $VAR & "/chrome-win.zip"
					ElseIf StringInStr ( $PLATFORM , "mac" ) Or StringInStr ( $PLATFORM , "linux" ) Or StringInStr ( $PLATFORM , "android" ) Then
						$LATESTURLS = $HOST & "/" & $URLBASE & "/" & $OSARCH & "/" & $VAR & "/chrome-" & $PLATFORM & ".zip"
					EndIf
					ExitLoop
				Else
					$ERROR = $LANGPARSEINFOFAILED
				EndIf
			EndIf
			_WINHTTPCLOSEHANDLE ( $HCONNECT )
		Next
		_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
		If $LATESTVER Then
			_SETVAR ( "DLInfo" , $LATESTVER & "|" & $LATESTURLS & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Chromium" ) )
		Else
			If $SLOOKUPERR <> "" Then $ERROR = $ERROR & " (" & $SLOOKUPERR & ")"
			_SETVAR ( "DLInfo" , "||1||1|" & $ERROR )
		EndIf
		Return
	EndIf
	If $BROWSERTYPE = "Edge" Then
		Switch $CHANNEL
		Case "Stable"
			If $NEED_X86 Then
				$AP = "msedge-stable-win-x86"
				$OSARCH = "x86"
			Else
				$AP = "msedge-stable-win-x64"
				$OSARCH = "x64"
			EndIf
		Case "Beta"
			If $NEED_X86 Then
				$AP = "msedge-beta-win-x86"
				$OSARCH = "x86"
			Else
				$AP = "msedge-beta-win-x64"
				$OSARCH = "x64"
			EndIf
		Case "Dev"
			If $NEED_X86 Then
				$AP = "msedge-dev-win-x86"
				$OSARCH = "x86"
			Else
				$AP = "msedge-dev-win-x64"
				$OSARCH = "x64"
			EndIf
		Case "Canary"
			If $NEED_X86 Then
				$AP = "msedge-canary-win-x86"
				$OSARCH = "x86"
			Else
				$AP = "msedge-canary-win-x64"
				$OSARCH = "x64"
			EndIf
		EndSwitch
		For $I = 1 To 3
			If $I > 1 Then Sleep ( 400 * ( $I - 1 ) )

			$DATA = "{""targetingAttributes"":{""AppAp"":"""",""AppCohort"":"""",""AppLang"":""de-de"",""AppRollout"":""1.0"",""AppVersion"":"""",""IsMachine"":""0"",""OsArch"":""" & $OSARCH & """,""OsPlatform"":""win"",""OsVersion"":"""",""Updater"":""MicrosoftEdgeUpdate"",""UpdaterVersion"":""1.3.183.29""}}"
			$ORECEIVED = _EDGE_POST ( $HHTTPOPEN , "/api/v1.1/contents/Browser/namespaces/Default/names/" & $AP & "/versions/latest?action=select" , $DATA )
			$POSITION = StringInStr ( $ORECEIVED , """Version"":""" )
			$URLTMP = StringMid ( $ORECEIVED , $POSITION + 11 , StringLen ( $ORECEIVED ) - $POSITION - 11 )
			$URL = StringSplit ( $URLTMP , """" )
			; No quote in the response means no version, not an out-of-bounds read.
			If UBound ( $URL ) >= 2 Then $EDGEVERSION = $URL [ 1 ]
			$VAR = $EDGEVERSION
			$DATA = "{}"
			$ORECEIVED = _EDGE_POST ( $HHTTPOPEN , "/api/v1.1/internal/contents/Browser/namespaces/Default/names/" & $AP & "/versions/" & $EDGEVERSION & "/files?action=GenerateDownloadInfo&foregroundPriority=true" , $DATA )
			If $OSARCH == "x86" Then
				$POSITION = StringInStr ( $ORECEIVED , """Url"":""" )
				$POSITION2 = StringInStr ( $ORECEIVED , """,""FileId""" )
				$EDGELENGTH = $POSITION2 - $POSITION
				$URL4 = StringMid ( $ORECEIVED , $POSITION + 7 , $EDGELENGTH - 7 )
			ElseIf $OSARCH == "x64" Then
				$SJSON = StringTrimLeft ( $ORECEIVED , 1 )
				$SJSON = StringTrimRight ( $SJSON , 1 )
				Local $APARTS = StringSplit ( $SJSON , "},{" , 3 )
				Local $SCORRECTURL = ""
				For $I = 0 To UBound ( $APARTS ) - 1
					Local $SPART = $APARTS [ $I ]
					Local $SPATTERN = """FileId"":"""
					Local $IPOS = StringInStr ( $SPART , $SPATTERN )
					If $IPOS > 0 Then
						$SPART = StringTrimLeft ( $SPART , $IPOS + StringLen ( $SPATTERN ) - 1 )
						$IPOS = StringInStr ( $SPART , """," , 3 )
						If $IPOS > 0 Then
							Local $SFILEID = StringLeft ( $SPART , $IPOS - 1 )
							If COUNTUNDERSCORES ( $SFILEID ) = 2 Then
								$IPOS = StringInStr ( $APARTS [ $I ] , """Url"":""" )
								If $IPOS > 0 Then
									$SPATTERN = """Url"":"""
									$IPOS = StringInStr ( $APARTS [ $I ] , $SPATTERN )
									If $IPOS > 0 Then
										$APARTS [ $I ] = StringTrimLeft ( $APARTS [ $I ] , $IPOS + StringLen ( $SPATTERN ) - 1 )
										$IPOS = StringInStr ( $APARTS [ $I ] , """," )
										If $IPOS > 0 Then
											$SCORRECTURL = StringLeft ( $APARTS [ $I ] , $IPOS - 1 )
										EndIf
									Else
										$SCORRECTURL = ""
									EndIf
								EndIf
							EndIf
						EndIf
					EndIf
				Next
				If Not $SCORRECTURL = "" Then
					$URL4 = $SCORRECTURL
				Else
					EDGEDOWNLOAD ( )
					Exit
				EndIf
			EndIf
			_SETVAR ( "DLInfo" , "|||||" & StringFormat ( $LANGGETCHROMECHANCES , "Edge" , $I ) )
			$LATESTVER = $VAR
			; Microsoft returns a plain-http delivery URL. Try https first and keep the
			; http URL as a fallback, so the installer is never fetched in the clear if
			; the CDN supports TLS.
			$LATESTURLS = $URL4
			If StringLeft ( StringLower ( $URL4 ) , 7 ) = "http://" Then
				$LATESTURLS = "https://" & StringMid ( $URL4 , 8 ) & " " & $URL4
			EndIf
			_WINHTTPCLOSEHANDLE ( $HCONNECT )
		Next
		_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
		If $LATESTVER Then
			_SETVAR ( "DLInfo" , $LATESTVER & "|" & $LATESTURLS & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Edge" ) )
		Else
			If $SLOOKUPERR <> "" Then $ERROR = $ERROR & " (" & $SLOOKUPERR & ")"
			_SETVAR ( "DLInfo" , "||1||1|" & $ERROR )
		EndIf
		Return
	EndIf
	If $BROWSERTYPE = "Chrome" Then
		If $PLATFORM = "win" Then
			; Chrome for Testing is the primary source: official JSON API, direct ZIP,
			; no installer unpacking and no dependency on the Omaha update service.
			Local $CFT = ""
			For $CFTI = 1 To 3
				$CFT = _CFT_GETLATEST ( $HHTTPOPEN , $CHANNEL , $NEED_X86 )
				If $CFT <> "" Then ExitLoop
			Next
			If $CFT <> "" Then
				Local $ACFT = StringSplit ( $CFT , "|" , 2 )
				If UBound ( $ACFT ) = 2 Then
					_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
					IniWrite ( $INIFILE , "Cache" , "PackageHash" , "" )
					_SETVAR ( "DLInfo" , $ACFT [ 0 ] & "|" & $ACFT [ 1 ] & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Chrome" ) )
					Return
				EndIf
			EndIf
			$VERSION1 = "10.0.26100.1742"
			Switch $CHANNEL
			Case "Stable"
				$APPID = "{8A69D345-D564-463C-AFF1-A69D9E530F96}"
				If $NEED_X86 Then
					$AP = ""
					$OSARCH = "x86"
				Else
					$AP = ""
				EndIf
			Case "Beta"
				$APPID = "{8A69D345-D564-463C-AFF1-A69D9E530F96}"
				If $NEED_X86 Then
					$AP = "1.1-beta"
					$OSARCH = "x86"
				Else
					$AP = "x64-beta-multi-chrome"
				EndIf
			Case "Dev"
				$APPID = "{8A69D345-D564-463C-AFF1-A69D9E530F96}"
				If $NEED_X86 Then
					$AP = "2.0-dev"
					$OSARCH = "x86"
				Else
					$AP = "x64-dev-multi-chrome"
				EndIf
			Case "Canary"
				$APPID = "{4EA16AC7-FD5A-47C3-875B-DBF4A2008C20}"
				If $NEED_X86 Then
					$AP = "x86-canary"
					$OSARCH = "x86"
				Else
					$AP = "x64-canary"
				EndIf
			EndSwitch
		ElseIf $PLATFORM = "mac" Then
			$VERSION1 = "46.0.2490.86"
			Switch $CHANNEL
			Case "Stable"
				$APPID = "com.google.Chrome"
				$AP = ""
			Case "Beta"
				$APPID = "com.google.Chrome.beta"
				$AP = "betachannel"
			Case "Dev"
				$APPID = "com.google.Chrome.dev"
				$AP = "devchannel"
			Case "Canary"
				$APPID = "com.google.Chrome.Canary"
				$AP = ""
			EndSwitch
		EndIf
		Local $A = MemGetStats ( )
		Local $PHYSMEMORY = Round ( $A [ 1 ] / 1024 / 1024 )
		$DATA = "<?xml version=""1.0"" encoding=""UTF-8""?><request protocol=""3.0"" version=""1.3.23.9"" shell_version=""1.3.21.103"" ismachine=""0"" sessionid=""{3597644B-2952-4F92-AE55-D315F45F80A5}"" installsource=""ondemandcheckforupdate"" requestid=""{CD7523AD-A40D-49F4-AEEF-8C114B804658}"" dedup=""cr"">" & "<hw physmemory=""12582912"" sse=""1"" sse2=""1"" sse3=""1"" ssse3=""1"" sse41=""1"" sse42=""1"" avx=""1""/>" & "<os platform=""" & $PLATFORM & """ version=""" & $VERSION1 & """ arch=""" & $OSARCH & """/>" & "<app appid=""" & $APPID & """ version="""" nextversion="""" ap=""" & $AP & """ lang=""en-US""><updatecheck/></app></request>"
		For $I = 1 To 3
			If $I > 1 Then Sleep ( 400 * ( $I - 1 ) )

			_SETVAR ( "DLInfo" , "|||||" & StringFormat ( $LANGGETCHROMECHANCES , "Chrome" , $I ) )
			$HCONNECT = _WINHTTPCONNECT ( $HHTTPOPEN , "https://tools.google.com" )
			$VAR = _WINHTTPSIMPLESSLREQUEST ( $HCONNECT , "POST" , "service/update2" , Default , $DATA , "User-Agent: Google Update/1.3.32.7;winhttp;cup-ecdsa" )
			$ERROR = @error
			_WINHTTPCLOSEHANDLE ( $HCONNECT )
			If $ERROR Then
				$ERROR = $LANGNOSERVERRESP
			Else
				$MATCH = StringRegExp ( $VAR , "(?i)<manifest +version=""(.+?)"".* name=""(.+?)""" , 1 )
				If @error Then
					$ERROR = $LANGPARSEINFOFAILED
				Else
					$ERROR = ""
					ExitLoop
				EndIf
			EndIf
			_WINHTTPCLOSEHANDLE ( $HCONNECT )
		Next
		If Not $ERROR Then
			$VERSION = $MATCH [ 0 ]
			$NAME = $MATCH [ 1 ]
			; https only: the manifest also lists plain-http mirrors, and they used to be tried first.
			$MATCH = StringRegExp ( $VAR , "(?i)<url +codebase=""(https://.+?)""" , 3 )
			Local $AHASH = StringRegExp ( $VAR , "(?i)<package [^>]*hash_sha256=""([0-9a-f]{64})""" , 1 )
			If Not @error Then IniWrite ( $INIFILE , "Cache" , "PackageHash" , StringLower ( $AHASH [ 0 ] ) )
			If Not @error Then
				For $I = 0 To UBound ( $MATCH ) - 1
					$LATESTURLS &= " " & $MATCH [ $I ] & $NAME
				Next
				$LATESTVER = $VERSION
				$LATESTURLS = StringStripWS ( $LATESTURLS , 3 )
			EndIf
		EndIf
		_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
		If $LATESTVER Then
			_SETVAR ( "DLInfo" , $LATESTVER & "|" & $LATESTURLS & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Chrome" ) )
		Else
			If $SLOOKUPERR <> "" Then $ERROR = $ERROR & " (" & $SLOOKUPERR & ")"
			_SETVAR ( "DLInfo" , "||1||1|" & $ERROR )
		EndIf
	EndIf
	If $BROWSERTYPE = "Cromite" Then
		If $PLATFORM = "win" Then
			Local $CR = _CROMITE_LATEST ( $HHTTPOPEN , $NEED_X86 )
			If $CR <> "" Then
				Local $ACR = StringSplit ( $CR , "|" , 2 )
				If UBound ( $ACR ) = 2 Then
					_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
					_SETVAR ( "DLInfo" , $ACR [ 0 ] & "|" & $ACR [ 1 ] & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Cromite" ) )
					Return
				EndIf
			EndIf
			_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
			If $SLOOKUPERR <> "" Then $ERROR = $ERROR & " (" & $SLOOKUPERR & ")"
			_SETVAR ( "DLInfo" , "||1||1|" & $ERROR )
			Return
		EndIf
	EndIf
	If $BROWSERTYPE = "Supermium" Then
		If $PLATFORM = "win" Then
			; A portable ZIP per release; nothing to unpack twice.
			Local $SM = _SUPERMIUM_LATEST ( $HHTTPOPEN , $NEED_X86 )
			If $SM <> "" Then
				Local $ASM = StringSplit ( $SM , "|" , 2 )
				If UBound ( $ASM ) = 2 Then
					_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
					_SETVAR ( "DLInfo" , $ASM [ 0 ] & "|" & $ASM [ 1 ] & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Supermium" ) )
					Return
				EndIf
			EndIf
			_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
			If $SLOOKUPERR <> "" Then $ERROR = $ERROR & " (" & $SLOOKUPERR & ")"
			_SETVAR ( "DLInfo" , "||1||1|" & $ERROR )
			Return
		EndIf
	EndIf
	If $BROWSERTYPE = "Brave" Then
		If $PLATFORM = "win" Then
			; Brave publishes a portable ZIP per release; prefer it over the Omaha
			; installer path, which has to be unpacked afterwards.
			Local $BG = _BRAVE_GITHUB_LATEST ( $HHTTPOPEN , $NEED_X86 )
			If $BG <> "" Then
				Local $ABG = StringSplit ( $BG , "|" , 2 )
				If UBound ( $ABG ) = 2 Then
					_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
					_SETVAR ( "DLInfo" , $ABG [ 0 ] & "|" & $ABG [ 1 ] & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Brave" ) )
					Return
				EndIf
			EndIf
			Switch $CHANNEL
			Case "Release"
				$APPID = "{AFE6A462-C574-4B8A-AF43-4CC60DF4563B}"
				If $NEED_X86 Then
					$AP = "x86-rel"
					$OSARCH = "x86"
				Else
					$AP = "x64-rel"
					$OSARCH = "x64"
				EndIf
			Case "Beta"
				$APPID = "{103BD053-949B-43A8-9120-2E424887DE11}"
				If $NEED_X86 Then
					$AP = "x86-be"
					$OSARCH = "x86"
				Else
					$AP = "x64-be"
					$OSARCH = "x64"
				EndIf
			Case "Dev"
				$APPID = "{CB2150F2-595F-4633-891A-E39720CE0531}"
				If $NEED_X86 Then
					$AP = "x86-dev"
					$OSARCH = "x86"
				Else
					$AP = "x64-dev"
					$OSARCH = "x64"
				EndIf
			Case "Nightly"
				$APPID = "{C6CB981E-DB30-4876-8639-109F8933582C}"
				If $NEED_X86 Then
					$AP = "x86-ni"
					$OSARCH = "x86"
				Else
					$AP = "x64-ni"
					$OSARCH = "x64"
				EndIf
			EndSwitch
		EndIf
		$DATA = "<?xml version=""1.0"" encoding=""UTF-8""?><request protocol=""3.0"" version=""1.3.99.0"" shell_version=""1.3.99.0"" ismachine=""1"" sessionid=""{11111111-1111-1111-1111-111111111111}"" installsource=""taggedmi"" testsource=""auto"" requestid=""{11111111-1111-1111-1111-111111111111}"" dedup=""cr""><os platform=""win"" version="""" sp="""" arch=""" & $OSARCH & """/><app appid=""" & $APPID & """ version="""" nextversion="""" ap=""" & $AP & """ lang=""en"" brand="""" client="""" installage=""-1"" installdate=""-1""><updatecheck/></app></request>"
		For $I = 1 To 3
			If $I > 1 Then Sleep ( 400 * ( $I - 1 ) )

			_SETVAR ( "DLInfo" , "|||||" & StringFormat ( $LANGGETCHROMECHANCES , "Brave" , $I ) )
			$HCONNECT = _WINHTTPCONNECT ( $HHTTPOPEN , "https://updates.bravesoftware.com" )
			$VAR = _WINHTTPSIMPLESSLREQUEST ( $HCONNECT , "POST" , "service/update2" , Default , $DATA , "User-Agent: Google Update/1.3.101.0;winhttp" )
			$ERROR = @error
			If $ERROR Then
				$ERROR = $LANGNOSERVERRESP
			Else
				$MANIFESTMATCH = StringRegExp ( $VAR , "(?i)<manifest version=""([^""]+)""" , 3 )
				$LATESTVER = $MANIFESTMATCH [ 0 ]
				$URLMATCH = StringRegExp ( $VAR , "(?i)<url codebase=""([^""]+)""" , 3 )
				$CODEBASEURLS = $URLMATCH [ 0 ]
				$PACKAGEMATCH = StringRegExp ( $VAR , "(?i)<package name=""(.+?)""" , 1 )
				$PACKAGEURL = $PACKAGEMATCH [ 0 ]
				$LATESTURLS = $CODEBASEURLS & $PACKAGEURL
			EndIf
			_WINHTTPCLOSEHANDLE ( $HCONNECT )
		Next
		_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
		If $LATESTVER Then
			_SETVAR ( "DLInfo" , $LATESTVER & "|" & $LATESTURLS & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Brave" ) )
		Else
			If $SLOOKUPERR <> "" Then $ERROR = $ERROR & " (" & $SLOOKUPERR & ")"
			_SETVAR ( "DLInfo" , "||1||1|" & $ERROR )
		EndIf
	EndIf
	If $BROWSERTYPE = "Cent" Then
		Local $SCENT = _CENT_LATEST ( $HHTTPOPEN , $NEED_X86 )
		If $SCENT <> "" Then
			Local $ACENT = StringSplit ( $SCENT , "|" , 2 )
			If UBound ( $ACENT ) = 2 Then
				_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
				_SETVAR ( "DLInfo" , $ACENT [ 0 ] & "|" & $ACENT [ 1 ] & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Cent" ) )
				Return
			EndIf
		EndIf
		$LATESTURLS = "https://www.centbrowser.com/"
		If $LATESTURLS Then
			_SETVAR ( "DLInfo" , $LATESTVER & "|" & $LATESTURLS & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Cent" ) )
		Else
			If $SLOOKUPERR <> "" Then $ERROR = $ERROR & " (" & $SLOOKUPERR & ")"
			_SETVAR ( "DLInfo" , "||1||1|" & $ERROR )
		EndIf
		Return
	EndIf
	If StringInStr ( $BROWSERTYPE , "Vivaldi" ) Then
		; Vivaldi publishes a Sparkle appcast per architecture. It used to be a link
		; to a download page, which never downloaded anything.
		Local $SVIV = _VIVALDI_LATEST ( $HHTTPOPEN , $NEED_X86 )
		If $SVIV <> "" Then
			Local $AVIV = StringSplit ( $SVIV , "|" , 2 )
			If UBound ( $AVIV ) = 2 Then
				_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
				_SETVAR ( "DLInfo" , $AVIV [ 0 ] & "|" & $AVIV [ 1 ] & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Vivaldi" ) )
				Return
			EndIf
		EndIf
		$LATESTURLS = "https://vivaldi.com/download/"
		If $LATESTURLS Then
			_SETVAR ( "DLInfo" , $LATESTVER & "|" & $LATESTURLS & "|1|1||" & StringFormat ( $LANGUPDATEGOT , "Vivaldi" ) )
		Else
			If $SLOOKUPERR <> "" Then $ERROR = $ERROR & " (" & $SLOOKUPERR & ")"
			_SETVAR ( "DLInfo" , "||1||1|" & $ERROR )
		EndIf
		Return
	EndIf
EndFunc
Func RESETTIMER ( )
	_SETVAR ( "ResponseTimer" , _NOWCALC ( ) )
EndFunc
Func DOWNLOAD_CHROME ( $URLS , $LOCALFILE , $DOWNLOADTHREADS = 3 , $INIFILE = "MyBrowser.ini" , $PROXY = "" )
	Local $DOWNLOADINFO
	AdlibRegister ( "ResetTimer" , 1000 )
	If StringInStr ( $PROXY , "HTTP:" ) = 1 Then
		$ARR = StringSplit ( $PROXY , ":" , 2 )
		; A proxy string without a port used to index past the end of the array.
		If UBound ( $ARR ) >= 3 Then
			$PROXYSEVER = $ARR [ 1 ]
			$PROXYPORT = $ARR [ 2 ]
		EndIf
	EndIf
	Local $HHTTPOPEN , $RET , $ERROR
	Local $SSYSDPROXY = ""
	If $PROXY = "SYSTEM" Then
		Local $SSYSDNS = "" , $SSYSDPT = ""
		GETIEPROXY ( $SSYSDNS , $SSYSDPT )
		If $SSYSDNS <> "" Then $SSYSDPROXY = $SSYSDNS & ":" & $SSYSDPT
	EndIf
	If $SSYSDPROXY <> "" Then
		$HHTTPOPEN = _WINHTTPOPEN ( $USERAGENT , $WINHTTP_ACCESS_TYPE_NAMED_PROXY , $SSYSDPROXY , "localhost" )
	ElseIf $PROXY = "SYSTEM" Then
		$HHTTPOPEN = _WINHTTPOPEN ( $USERAGENT , $WINHTTP_ACCESS_TYPE_DEFAULT_PROXY )
	ElseIf $PROXYSEVER = "" Or $PROXYPORT = "" Then
		$HHTTPOPEN = _WINHTTPOPEN ( $USERAGENT )
	Else
		$HHTTPOPEN = _WINHTTPOPEN ( $USERAGENT , $WINHTTP_ACCESS_TYPE_NAMED_PROXY , $PROXYSEVER & ":" & $PROXYPORT , "localhost" )
	EndIf
	_WINHTTPSETTIMEOUTS ( $HHTTPOPEN , 0 , 5000 , 5000 , 5000 )
	$CHROMESOURCE = IniRead ( $INIFILE , "Settings" , "ChromeSource" , $GUANFANG )
	Local $I , $J , $A , $HCONNECT , $HREQUEST , $SHEADER , $URL
	Local $AURL = StringSplit ( $URLS , " " )
	For $J = 1 To 2
		For $I = 1 To $AURL [ 0 ]
			_SETVAR ( "DLInfo" , "|||||" & LANG ( "Update" , "Connecting" , "Connecting" ) & " " & $AURL [ $I ] )
			$A = HTTPPARSEURL ( $AURL [ $I ] )
			$HCONNECT = _WINHTTPCONNECT ( $HHTTPOPEN , $A [ 0 ] , $A [ 2 ] )
			If $A [ 2 ] = 443 Then
				$HREQUEST = _WINHTTPOPENREQUEST ( $HCONNECT , "GET" , $A [ 1 ] , Default , Default , Default , BitOR ( $WINHTTP_FLAG_SECURE , $WINHTTP_FLAG_ESCAPE_DISABLE ) )
			Else
				$HREQUEST = _WINHTTPOPENREQUEST ( $HCONNECT , "GET" , $A [ 1 ] )
			EndIf
			_WINHTTPSENDREQUEST ( $HREQUEST )
			_WINHTTPRECEIVERESPONSE ( $HREQUEST )
			$SHEADER = _WINHTTPQUERYHEADERS ( $HREQUEST , $WINHTTP_QUERY_STATUS_CODE )
			_WINHTTPCLOSEHANDLE ( $HREQUEST )
			_WINHTTPCLOSEHANDLE ( $HCONNECT )
			If $SHEADER = 200 Then
				$URL = $AURL [ $I ]
				ExitLoop 2
			EndIf
		Next
	Next
	If Not $URL Then
		_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
		_SETVAR ( "DLInfo" , "||1||1|" & LANG ( "Update" , "ConnectServerFailed" , "Connect to remote server failed" ) )
		Return
	Else
		Local $TEMPDIR = StringMid ( $LOCALFILE , 1 , StringInStr ( $LOCALFILE , "\" , 0 , - 1 ) - 1 )
		If Not FileExists ( $TEMPDIR ) Then DirCreate ( $TEMPDIR )
		If FileExists ( $LOCALFILE ) Then FileDelete ( $LOCALFILE )
		Local $HDLFILE = FileOpen ( $LOCALFILE , 25 )
		While 1
			$RET = __DOWNLOADCHROME ( $URL , $LOCALFILE , $HDLFILE , $DOWNLOADTHREADS , $HHTTPOPEN , $DOWNLOADINFO )
			$ERROR = @error
			_SETVAR ( "DLInfo" , $RET )
			For $I = 0 To UBound ( $DOWNLOADINFO ) - 1
				If Not $DOWNLOADINFO [ $I ] [ 3 ] Or $DOWNLOADINFO [ $I ] [ 3 ] = - 1 Then ContinueLoop
				_WINHTTPCLOSEHANDLE ( $DOWNLOADINFO [ $I ] [ 3 ] )
				_WINHTTPCLOSEHANDLE ( $DOWNLOADINFO [ $I ] [ 4 ] )
			Next
			If $ERROR <> 10 Then ExitLoop
			While 1
				Sleep ( 100 )
				If _GETVAR ( "ResumeDownload" ) = 1 Then
					_SETVAR ( "ResumeDownload" , 0 )
					ExitLoop 1
				EndIf
				If Not WinExists ( $__HWND_VARS ) Then ExitLoop 2
			WEnd
		WEnd
		FileClose ( $HDLFILE )
		If Not WinExists ( $__HWND_VARS ) Then
			DirRemove ( $TEMPDIR , 1 )
		EndIf
	EndIf
	_WINHTTPCLOSEHANDLE ( $HHTTPOPEN )
EndFunc
Func __DOWNLOADCHROME ( $URL , $LOCALFILE , $HDLFILE , $DOWNLOADTHREADS , $HHTTPOPEN , ByRef $DOWNLOADINFO )
	Local $I , $HEADER , $REMOTESIZE , $ATHREAD , $MATCH
	Local $TEMPDIR = StringMid ( $LOCALFILE , 1 , StringInStr ( $LOCALFILE , "\" , 0 , - 1 ) - 1 )
	Local $RESUME = IsArray ( $DOWNLOADINFO )
	Local $LANGDOWNLOADINGCHROME = LANG ( "Update" , "DownloadingChrome" , "Downloading" )
	If Not $RESUME Then
		_SETVAR ( "DLInfo" , "|||||" & LANG ( "Update" , "ConnectingServer" , "Connecting remote server ..." ) )
		For $I = 1 To 3
			If $I > 1 Then Sleep ( 400 * ( $I - 1 ) )

			$ATHREAD = CREATETHREAD ( $URL , $HHTTPOPEN , "10-20" )
			$HEADER = _WINHTTPQUERYHEADERS ( $ATHREAD [ 0 ] )
			_WINHTTPCLOSEHANDLE ( $ATHREAD [ 0 ] )
			_WINHTTPCLOSEHANDLE ( $ATHREAD [ 1 ] )
			If StringRegExp ( $HEADER , "(?is)^HTTP/[\d\.]+ +2" ) Then ExitLoop
			Sleep ( 500 )
			If Not WinExists ( $__HWND_VARS ) Then ExitLoop
		Next
		If Not $ATHREAD [ 0 ] Or $HEADER = "" Then
			Return SetError ( 1 , 0 , "||1||1|" & LANG ( "Update" , "ConnectServerFailed" , "Connect to remote server failed" ) )
		EndIf
		If StringRegExp ( $HEADER , "(?is)^HTTP/[\d\.]+ +200 " ) Then
			Dim $DOWNLOADINFO [ 1 ] [ 5 ] = [ [ 0 , 0 , 0 ] ]
			$MATCH = StringRegExp ( $HEADER , "(?im)Content-Length: *(\d+)" , 1 )
			If Not @error Then
				$REMOTESIZE = $MATCH [ 0 ]
				$DOWNLOADINFO [ 0 ] [ 2 ] = $REMOTESIZE - 1
			EndIf
		Else
			Dim $DOWNLOADINFO [ $DOWNLOADTHREADS ] [ 5 ]
			$MATCH = StringRegExp ( $HEADER , "(?im)^Content-Range: *bytes +\d+-\d+/(\d+)" , 1 )
			If Not @error Then
				$REMOTESIZE = $MATCH [ 0 ]
				Local $CHUNKS = UBound ( $DOWNLOADINFO )
				Local $CHUNKSIZE = Ceiling ( $REMOTESIZE / $CHUNKS )
				Local $POINTER = 0
				$DOWNLOADINFO [ $CHUNKS - 1 ] [ 2 ] = $REMOTESIZE - 1
				For $I = 0 To $CHUNKS - 1
					$DOWNLOADINFO [ $I ] [ 0 ] = $POINTER
					$DOWNLOADINFO [ $I ] [ 1 ] = $POINTER
					$POINTER += $CHUNKSIZE
					If $I <> $CHUNKS - 1 Then $DOWNLOADINFO [ $I ] [ 2 ] = $POINTER
					$POINTER += 1
				Next
			EndIf
		EndIf
		If Not $REMOTESIZE Then
			Dim $DOWNLOADINFO [ 1 ] [ 5 ] = [ [ 0 , 0 , 0 ] ]
		EndIf
		IniWrite ( $TEMPDIR & "\Update.ini" , "general" , "size" , $REMOTESIZE )
	EndIf
	_SETVAR ( "DLInfo" , StringFormat ( "|||||%s ..." , $LANGDOWNLOADINGCHROME ) )
	Local $RANGE , $J
	For $I = 0 To UBound ( $DOWNLOADINFO ) - 1
		If Not WinExists ( $__HWND_VARS ) Then ExitLoop
		If $DOWNLOADINFO [ $I ] [ 2 ] Then
			If $DOWNLOADINFO [ $I ] [ 1 ] > $DOWNLOADINFO [ $I ] [ 2 ] Then ContinueLoop
			$RANGE = $DOWNLOADINFO [ $I ] [ 1 ] & "-" & $DOWNLOADINFO [ $I ] [ 2 ]
		EndIf
		For $J = 1 To 2
			If Not WinExists ( $__HWND_VARS ) Then ExitLoop
			$ATHREAD = CREATETHREAD ( $URL , $HHTTPOPEN , $RANGE )
			If Not @error Then ExitLoop
			Sleep ( 200 )
		Next
		If $I = 0 And _WINHTTPQUERYHEADERS ( $ATHREAD [ 0 ] , $WINHTTP_QUERY_STATUS_CODE ) = 200 Then
			$DOWNLOADINFO [ $I ] [ 0 ] = 0
			$DOWNLOADINFO [ $I ] [ 1 ] = 0
		EndIf
		$DOWNLOADINFO [ $I ] [ 3 ] = $ATHREAD [ 0 ]
		$DOWNLOADINFO [ $I ] [ 4 ] = $ATHREAD [ 1 ]
	Next
	Local $N , $DATA , $RECVERROR , $RECVLEN , $MSG , $BYTES
	Local $IREAD = 0 , $IDONE = 0 , $IELAPSED = 0
	Local $THREADS = UBound ( $DOWNLOADINFO )
	Local $T = TimerInit ( )
	Local $TIMEDIFF , $TIMEINIT = $T
	Local $SPEED , $PROGRESS
	Local $ERRORTHREADS , $LIVETHREADS , $FILEERROR , $COMPLETE = 0
	Local $SIZE = 0 , $A
	Local $S [ 50 ]
	$REMOTESIZE = $DOWNLOADINFO [ $THREADS - 1 ] [ 2 ] + 1
	If $RESUME Then
		For $I = 0 To $THREADS - 1
			$SIZE += $DOWNLOADINFO [ $I ] [ 1 ] - $DOWNLOADINFO [ $I ] [ 0 ]
		Next
	EndIf
	For $I = 0 To UBound ( $S ) - 1
		$S [ $I ] = "0:" & $SIZE
	Next
	Do
		If Not WinExists ( $__HWND_VARS ) Then ExitLoop
		For $I = 0 To $THREADS - 1
			If Not WinExists ( $__HWND_VARS ) Then ExitLoop 2
			If Not $DOWNLOADINFO [ $I ] [ 3 ] Or $DOWNLOADINFO [ $I ] [ 3 ] = - 1 Then
				ContinueLoop
			EndIf
			If $COMPLETE Then
				$COMPLETE = 0
				$RECVERROR = - 1
				$RECVLEN = 0
			Else
				If _WINHTTPQUERYDATAAVAILABLE ( $DOWNLOADINFO [ $I ] [ 3 ] ) Then
					$BYTES = @extended
				Else
					$BYTES = Default
				EndIf
				; QueryDataAvailable reports what has landed so far - often 8 KB - and reading
				; exactly that caps the whole download at loop-iteration speed. Ask for a real
				; buffer; WinHttpReadData still returns as soon as data is available.
				$IREAD = 65536
				If $BYTES <> Default And $BYTES > $IREAD Then $IREAD = $BYTES
				$DATA = _WINHTTPREADDATA ( $DOWNLOADINFO [ $I ] [ 3 ] , 2 , $IREAD )
				$RECVERROR = @error
				$RECVLEN = @extended
			EndIf
			If $RECVERROR = - 1 Then
				_WINHTTPCLOSEHANDLE ( $DOWNLOADINFO [ $I ] [ 3 ] )
				_WINHTTPCLOSEHANDLE ( $DOWNLOADINFO [ $I ] [ 4 ] )
				$DOWNLOADINFO [ $I ] [ 3 ] = - 1
				$DOWNLOADINFO [ $I ] [ 4 ] = - 1
				$N = 0
				For $J = 0 To $THREADS - 1
					If Not $DOWNLOADINFO [ $J ] [ 3 ] Then
						$N = $J
						ExitLoop
					EndIf
				Next
				If $N Then
					For $J = 1 To 3
						Sleep ( 200 )
						$ATHREAD = CREATETHREAD ( $URL , $HHTTPOPEN , $DOWNLOADINFO [ $N ] [ 1 ] & "-" & $DOWNLOADINFO [ $N ] [ 2 ] )
						If Not @error Then
							$DOWNLOADINFO [ $N ] [ 3 ] = $ATHREAD [ 0 ]
							$DOWNLOADINFO [ $N ] [ 4 ] = $ATHREAD [ 1 ]
							ExitLoop
						EndIf
					Next
				EndIf
			ElseIf $RECVERROR Then
				_WINHTTPCLOSEHANDLE ( $DOWNLOADINFO [ $I ] [ 3 ] )
				_WINHTTPCLOSEHANDLE ( $DOWNLOADINFO [ $I ] [ 4 ] )
				$DOWNLOADINFO [ $I ] [ 3 ] = 0
				$DOWNLOADINFO [ $I ] [ 4 ] = 0
				For $J = 1 To 3
					Sleep ( 200 )
					$ATHREAD = CREATETHREAD ( $URL , $HHTTPOPEN , $DOWNLOADINFO [ $I ] [ 1 ] & "-" & $DOWNLOADINFO [ $I ] [ 2 ] )
					If Not @error Then
						$DOWNLOADINFO [ $I ] [ 3 ] = $ATHREAD [ 0 ]
						$DOWNLOADINFO [ $I ] [ 4 ] = $ATHREAD [ 1 ]
						ExitLoop
					EndIf
				Next
			ElseIf $RECVLEN Then
				FileSetPos ( $HDLFILE , $DOWNLOADINFO [ $I ] [ 1 ] , 0 )
				If Not FileWrite ( $HDLFILE , $DATA ) Then
					$FILEERROR = 1
					ExitLoop
				Else
					$DOWNLOADINFO [ $I ] [ 1 ] += $RECVLEN
					If $DOWNLOADINFO [ $I ] [ 1 ] > $DOWNLOADINFO [ $I ] [ 2 ] + 1 Then
						$DOWNLOADINFO [ $I ] [ 1 ] = $DOWNLOADINFO [ $I ] [ 2 ] + 1
						$COMPLETE = 1
						$I = $I - 1
					EndIf
				EndIf
			EndIf
		Next
		$SIZE = 0
		$ERRORTHREADS = 0
		$LIVETHREADS = 0
		For $I = 0 To $THREADS - 1
			$SIZE += $DOWNLOADINFO [ $I ] [ 1 ] - $DOWNLOADINFO [ $I ] [ 0 ]
			If $DOWNLOADINFO [ $I ] [ 3 ] = 0 Then
				$ERRORTHREADS += 1
			ElseIf $DOWNLOADINFO [ $I ] [ 3 ] <> - 1 Then
				$LIVETHREADS += 1
			EndIf
		Next
		If $FILEERROR Then
			Return SetError ( 2 , 0 , $SIZE & "|" & $REMOTESIZE & "|1||2|" & LANG ( "Update" , "SaveFileFailed" , "Save data failed" ) )
		EndIf
		If Not $LIVETHREADS And $ERRORTHREADS Then
			Return SetError ( 10 , 0 , $SIZE & "|" & $REMOTESIZE & "|1||10|" )
		EndIf
		If TimerDiff ( $T ) > 200 Then
			$SPEED = 0
			$SETATEXT = ""
			$T = TimerInit ( )
			$TIMEDIFF = TimerDiff ( $TIMEINIT )
			_ARRAYPUSH ( $S , $TIMEDIFF & ":" & $SIZE )
			$A = StringSplit ( $S [ 0 ] , ":" )
			If $A [ 0 ] >= 2 Then
				Local $SSPEEDNUM = 0
				Local $DELTA = $TIMEDIFF - $A [ 1 ]
				; A zero divisor is a hard AutoIt error. Two samples can land in the same
				; millisecond, and that used to stop the whole download.
				If $DELTA > 0 Then $SSPEEDNUM = ( $SIZE - $A [ 2 ] ) / $DELTA / 1.024
				; B7: remaining time is what people actually want from a progress line.
				If $SSPEEDNUM > 0 And $REMOTESIZE > $SIZE Then
					Local $IETA = Int ( ( $REMOTESIZE - $SIZE ) / ( $SSPEEDNUM * 1.024 ) )
					If $IETA > 0 Then
						If $IETA >= 60 Then
							$SETATEXT = StringFormat ( " · %dm %02ds left" , Int ( $IETA / 60 ) , Mod ( $IETA , 60 ) )
						Else
							$SETATEXT = StringFormat ( " · %ds left" , $IETA )
						EndIf
					EndIf
				EndIf
				If $SSPEEDNUM < 1000 Then
					$SPEED = StringFormat ( "%.1fKB/s" , $SSPEEDNUM )
				Else
					$SPEED = StringFormat ( "%.1fMB/s" , $SSPEEDNUM / 1024 )
				EndIf
			EndIf
			$PROGRESS = StringFormat ( "%.1f%% - %.1fMB / %.1fMB - %s%s" , $SIZE / $REMOTESIZE * 100 , $SIZE / 1024 / 1024 , $REMOTESIZE / 1024 / 1024 , $SPEED , $SETATEXT )
			_SETVAR ( "DLInfo" , StringFormat ( "%d|%d||||%s ...  %s" , $SIZE , $REMOTESIZE , $LANGDOWNLOADINGCHROME , $PROGRESS ) )
		EndIf
	Until Not $LIVETHREADS
	; Say what actually happened: a throughput figure turns "it felt slow" into a number
	; and shows whether the segments overlapped.
	$IELAPSED = Int ( TimerDiff ( $TIMEINIT ) / 1000 )
	If $IELAPSED < 1 Then $IELAPSED = 1
	FileClose ( $HDLFILE )
	; Measure after the close: the size is not on disk until the handle is released.
	$IDONE = FileGetSize ( $LOCALFILE )
	_LOG ( "download: " & $IDONE & " bytes in " & $IELAPSED & "s (" & Int ( $IDONE / 1024 / $IELAPSED ) & " KB/s, " & $THREADS & " segments)" )
	FileSetAttrib ( $LOCALFILE , "+A" )
	If $REMOTESIZE And $REMOTESIZE <> FileGetSize ( $LOCALFILE ) Then
		Return SetError ( 3 , 0 , $SIZE & "|" & $REMOTESIZE & "|1||3|" & LANG ( "Update" , "InstallerSizeError" , "Downloaded file size error" ) )
	Else
		Return SetError ( 0 , 0 , $SIZE & "|" & $REMOTESIZE & "|1|1||" & LANG ( "Update" , "ChromeDownloadFinished" , "Browser download finished" ) )
	EndIf
EndFunc
Func CREATETHREAD ( $URL , $HHTTPOPEN , $RANGE = "" )
	Local $HHTTPCONNECT , $HHTTPREQUEST , $AHANDLE
	Local $AURL = HTTPPARSEURL ( $URL )
	$HHTTPCONNECT = _WINHTTPCONNECT ( $HHTTPOPEN , $AURL [ 0 ] , $AURL [ 2 ] )
	If $AURL [ 2 ] = 443 Then
		$HHTTPREQUEST = _WINHTTPOPENREQUEST ( $HHTTPCONNECT , "GET" , $AURL [ 1 ] , Default , Default , Default , BitOR ( $WINHTTP_FLAG_SECURE , $WINHTTP_FLAG_ESCAPE_DISABLE ) )
	Else
		$HHTTPREQUEST = _WINHTTPOPENREQUEST ( $HHTTPCONNECT , "GET" , $AURL [ 1 ] )
	EndIf
	; The default receive buffer is 8 KB; ask for 64 KB so each read moves real data.
	_WINHTTPSETOPTION ( $HHTTPREQUEST , $WINHTTP_OPTION_READ_BUFFER_SIZE , 65536 )
	If $RANGE Then
		_WINHTTPSENDREQUEST ( $HHTTPREQUEST , "Range: bytes=" & $RANGE & @CRLF )
	Else
		_WINHTTPSENDREQUEST ( $HHTTPREQUEST )
	EndIf
	_WINHTTPRECEIVERESPONSE ( $HHTTPREQUEST )
	Local $HEADER = _WINHTTPQUERYHEADERS ( $HHTTPREQUEST , $WINHTTP_QUERY_STATUS_CODE )
	If StringLeft ( $HEADER , 1 ) <> "2" Or Not _WINHTTPQUERYDATAAVAILABLE ( $HHTTPREQUEST ) Then
		_WINHTTPCLOSEHANDLE ( $HHTTPREQUEST )
		_WINHTTPCLOSEHANDLE ( $HHTTPCONNECT )
		Dim $AHANDLE [ 2 ] = [ 0 , 0 ]
		Return SetError ( 1 , 0 , $AHANDLE )
	EndIf
	Dim $AHANDLE [ 2 ] = [ $HHTTPREQUEST , $HHTTPREQUEST ]
	Return SetError ( 0 , 0 , $AHANDLE )
EndFunc
Func _SETSTATUS ( $STEXT )
	; _GUICTRLSTATUSBAR_SETTEXT raised "Variable used without being declared" on a real
	; machine, inside the Settings window only - which is why a headless test never saw it.
	; A status bar must never be able to stop an install, so this uses a plain message.
	If Not IsHWnd ( $HSETTINGS ) Then Return 0
	If Not IsHWnd ( $HSTAUSBAR ) Then Return 0
	Local $IR = _SENDMESSAGE ( $HSTAUSBAR , 12 , 0 , $STEXT )
	Return $IR
EndFunc

Func _INSTALLFAIL ( $SMSG )
	; A message box in CLI mode blocks for ever: nobody is there to click OK. That is what
	; hung the headless install. Log always, show a box only when there is a window.
	_LOG ( "install failed: " & $SMSG )
	If IsHWnd ( $HSETTINGS ) Then MsgBox ( 64 , "MyBrowser" , $SMSG , 0 , $HSETTINGS )
EndFunc

Func INSTALLCHROME ( $CHROMEINSTALLER = "" )
	$CHANNEL = GUICtrlRead ( $HCHANNEL )
	$BROWSERTYPE = GUICtrlRead ( $HBROWSERTYPE )
	$CHROMEPATH = FULLPATH ( $CHROMEPATH )
	SPLITPATH ( $CHROMEPATH , $CHROMEDIR , $CHROMEEXE )
	Local $TEMPDIR = @ScriptDir & "\Temp\~update"
	; Declared once, here: a Local inside a loop body is what raised
	; "Variable used without being declared" at runtime.
	If Not FileExists ( $TEMPDIR ) Then DirCreate ( $TEMPDIR )
	If $CHROMEINSTALLER = "" Then $CHROMEINSTALLER = $TEMPDIR & "\installer.exe"
	$LANGEXTRACTINGCHROME = LANG ( "Update" , "ExtractingChrome" , "Extracting files" )
	If IsHWnd ( $HSETTINGS ) Then
		_SETSTATUS ( $LANGEXTRACTINGCHROME & " ..." )
	Else
		TraySetState ( 1 )
		TraySetClick ( 0 )
		TraySetToolTip ( "MyBrowser" )
		TraySetOnEvent ( $TRAY_EVENT_PRIMARYDOWN , "" )
		TrayTip ( "MyBrowser" , $LANGEXTRACTINGCHROME & " ..." , 5 , 1 )
	EndIf
	FileInstall ( "7z.exe" , $TEMPDIR & "\7z.exe" , 1 )
	FileInstall ( "7z.dll" , $TEMPDIR & "\7z.dll" , 1 )
	; A truncated download or an HTML error page saved as .exe fails deep inside
	; extraction with a misleading message. Test the archive first.
	Local $IPACKETOK = 1
	If Not FileExists ( $CHROMEINSTALLER ) Then
		$IPACKETOK = 0
	ElseIf FileGetSize ( $CHROMEINSTALLER ) < 1048576 Then
		$IPACKETOK = 0
	ElseIf RunWait ( $TEMPDIR & "\7z.exe t """ & $CHROMEINSTALLER & """ -y" , $TEMPDIR , @SW_HIDE ) <> 0 Then
		$IPACKETOK = 0
	EndIf
	; A9: compare against the vendor hash when one is known. One local, declared
	; immediately before it is used: a variable used before its Local line is exactly
	; what raised "Variable used without being declared" here.
	If FileExists ( $CHROMEINSTALLER ) And IniRead ( $INIFILE , "Cache" , "PackageHash" , "" ) <> "" Then
		Local $SHASH = _SHA256FILE ( $CHROMEINSTALLER )
		If $SHASH <> "" Then
			If $SHASH <> IniRead ( $INIFILE , "Cache" , "PackageHash" , "" ) Then
				_LOG ( "hash mismatch: vendor " & IniRead ( $INIFILE , "Cache" , "PackageHash" , "" ) & ", downloaded " & $SHASH )
			Else
				_LOG ( "hash verified against the vendor manifest" )
			EndIf
		EndIf
	EndIf
	If Not $IPACKETOK Then
		_LOG ( "archive failed integrity test: " & $CHROMEINSTALLER )
		_SHOWERROR ( LANG ( "Update" , "ArchiveCorrupt" , "The downloaded update package is incomplete or corrupt. Please try again." ) , 64 )
		If FileExists ( $CHROMEINSTALLER ) Then FileDelete ( $CHROMEINSTALLER )
		DirRemove ( $TEMPDIR , 1 )
		Return SetError ( 1 , 0 , 0 )
	EndIf
	$IEXTRACT = RunWait ( $TEMPDIR & "\7z.exe x """ & $CHROMEINSTALLER & """ -y" , $TEMPDIR , @SW_HIDE )
	If $IEXTRACT <> 0 Then
		_LOG ( "7z extraction failed with exit code " & $IEXTRACT )
		If StringRight ( $CHROMEINSTALLER , 4 ) = ".zip" Then _UNZIPWITHWINDOWS ( $CHROMEINSTALLER , $TEMPDIR )
	Else
		_LOG ( "7z extraction ok" )
		$ALOGH = FileFindFirstFile ( $TEMPDIR & "\*.*" )
		If $ALOGH <> - 1 Then
			$SENTRIES = ""
			While 1
				$SENTRY = FileFindNextFile ( $ALOGH )
				If @error Then ExitLoop
				$SATTRIB = FileGetAttrib ( $TEMPDIR & "\" & $SENTRY )
				If StringInStr ( $SATTRIB , "D" ) Then
					$SENTRIES &= $SENTRY & "\ "
				Else
					$SENTRIES &= $SENTRY & " "
				EndIf
			WEnd
			FileClose ( $ALOGH )
			_LOG ( "extracted entries: " & $SENTRIES )
		EndIf
	EndIf
	If FileExists ( $TEMPDIR & "\Chrome-bin\" ) Then
		$CHROMEEXE = "chrome.exe"
		$CHROMEPATH = RELATIVEPATH ( $CHROMEDIR & "\" & $CHROMEEXE )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
	ElseIf FileExists ( $TEMPDIR & "\chrome.exe" ) Then
		; A flat ZIP - Supermium and some forks unpack the browser at the root.
		$LATEST = FileGetVersion ( $TEMPDIR & "\chrome.exe" )
		$CHROMEEXE = "chrome.exe"
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\chrome.exe" )
		$CHROMEPATH = RELATIVEPATH ( $CHROMEDIR & "\" & $CHROMEEXE )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
	ElseIf _FINDBROWSEREXE ( $TEMPDIR , "chrome.exe" ) <> "" Then
		_LOG ( "extracted layout: " & _FINDBROWSEREXE ( $TEMPDIR , "chrome.exe" ) )
		; Chrome for Testing (chrome-win64 / chrome-win32) and Chromium snapshots
		; (chrome-win) both ship a plain ZIP with the browser in one subfolder.
		$ZD = _FINDBROWSEREXE ( $TEMPDIR , "chrome.exe" )
		; The version is already known from the feed. Reading it back means opening a
		; 200 MB freshly written executable, which antivirus scans on first access - it
		; blocked for minutes here. The post-apply check confirms it later.
		_LOG ( "install: after folder resolve" )
		$LATEST = $LATESTCHROMEVER
		If $BROWSERTYPE = "Chromium" Then
			$ISCHROMIUM = 1
		Else
			$ISCHROME = 1
		EndIf
		_LOG ( "install: before ini writes" )
		$CHROMEEXE = "chrome.exe"
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\chrome.exe" )
		IniWrite ( $INIFILE , "Settings" , "Params" , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HPARAMS , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
		_LOG ( "install: after ini writes" )
		_LOG ( "install: computing relative path" )
		$CHROMEPATH = RELATIVEPATH ( $CHROMEDIR & "\" & $CHROMEEXE )
		_LOG ( "install: relative path done" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		_LOG ( "install: cft branch done" )
	ElseIf FileExists ( $TEMPDIR & "\brave.exe" ) Then
		$ISBRAVEZIP = 1
		$LATEST = FileGetVersion ( $TEMPDIR & "\brave.exe" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Edge|Brave|Firefox|Vivaldi|Cent|Supermium|Cromite" , "Brave" )
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Brave" )
		If $CHANNEL = "Release" Or $CHANNEL = "Beta" Or $CHANNEL = "Dev" Or $CHANNEL = "Nightly" Then
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHANNEL , "|Release|Beta|Dev|Nightly" , $CHANNEL )
		Else
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHANNEL , "|Release|Beta|Dev|Nightly" , "Release" )
			IniWrite ( $INIFILE , "Settings" , "Channel" , "Release" )
		EndIf
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HX86 , $GUI_ENABLE )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HCHANNEL , $GUI_ENABLE )
		$CHROMEEXE = "brave.exe"
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\brave.exe" )
		IniWrite ( $INIFILE , "Settings" , "Params" , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HPARAMS , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
		$CHROMEPATH = ".\App\" & $CHROMEEXE
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
	ElseIf FileExists ( $TEMPDIR & "\chrome.7z" ) Then
		$CHROMEEXE = "chrome.exe"
		$CHROMEPATH = RELATIVEPATH ( $CHROMEDIR & "\" & $CHROMEEXE )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		RunWait ( $TEMPDIR & "\7z.exe x """ & $TEMPDIR & "\chrome.7z"" -y" , $TEMPDIR , @SW_HIDE )
		If FileExists ( $TEMPDIR & "\Chrome-bin\safemode.bat" ) Then
			$ISCENT = 1
		EndIf
	ElseIf FileExists ( $TEMPDIR & "\MSEDGE.7z" ) Then
		$ISEDGE = 1
		$CHROMEEXE = "msedge.exe"
		$CHROMEPATH = RELATIVEPATH ( $CHROMEDIR & "\" & $CHROMEEXE )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		RunWait ( $TEMPDIR & "\7z.exe x """ & $TEMPDIR & "\MSEDGE.7z"" -y" , $TEMPDIR , @SW_HIDE )
	ElseIf FileExists ( $TEMPDIR & "\vivaldi.7z" ) Then
		$ISVIVALDI = 1
		$CHROMEEXE = "vivaldi.exe"
		$CHROMEPATH = RELATIVEPATH ( $CHROMEDIR & "\" & $CHROMEEXE )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		RunWait ( $TEMPDIR & "\7z.exe x """ & $TEMPDIR & "\vivaldi.7z"" -y" , $TEMPDIR , @SW_HIDE )
	ElseIf FileExists ( $TEMPDIR & "\core\" ) Then
		$ISFIREFOX = 1
		$CHROMEEXE = "firefox.exe"
		$CHROMEPATH = RELATIVEPATH ( $CHROMEDIR & "\" & $CHROMEEXE )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
	ElseIf FileExists ( $TEMPDIR & "\safemode.bat" ) Then
		$ISCENTPRO = 1
		$CHROMEEXE = "chrome.exe"
		$CHROMEPATH = RELATIVEPATH ( $CHROMEDIR & "\" & $CHROMEEXE )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
	Else
		_INSTALLFAIL ( LANG ( "Update" , "NotAdapted" , "The program is not compatible, please manually decompress and install!" )  )
		DirRemove ( $TEMPDIR , 1 )
		Return SetError ( 1 , 0 , 0 )
	EndIf
	_LOG ( "install: pass 1 chain closed" )
	_LOG ( "ckpt 5371" )
	If $ISEDGE = 1 Then
		_LOG ( "ckpt 5372" )
		$LATEST = ""
		_LOG ( "ckpt 5373" )
		$SEARCH = FileFindFirstFile ( $TEMPDIR & "\Chrome-bin\" & "/*.*" )
		_LOG ( "ckpt 5374" )
		While 1
			_LOG ( "ckpt 5375" )
			$FILE = FileFindNextFile ( $SEARCH )
			_LOG ( "ckpt 5376" )
			If @error Then ExitLoop
			_LOG ( "ckpt 5377" )
			If $FILE = "." Or $FILE = ".." Then ContinueLoop
			_LOG ( "ckpt 5378" )
			If StringInStr ( FileGetAttrib ( $TEMPDIR & "\Chrome-bin\" & "/" & $FILE ) , "D" ) And StringRegExp ( $FILE , "^\d+(\.\d+)*$" ) Then
				_LOG ( "ckpt 5379" )
				$LATEST = $FILE
				_LOG ( "ckpt 5380" )
				ExitLoop
			EndIf
		WEnd
		_LOG ( "ckpt 5383" )
		FileClose ( $SEARCH )
		_LOG ( "ckpt 5384" )
		If $LATEST = "" Then
			_LOG ( "ckpt 5385" )
			_INSTALLFAIL ( LANG ( "Update" , "NotAdapted" , "The program is not compatible, please manually decompress and install!" )  )
			_LOG ( "ckpt 5386" )
			DirRemove ( $TEMPDIR , 1 )
			_LOG ( "ckpt 5387" )
			Return SetError ( 1 , 0 , 0 )
		EndIf
		_LOG ( "ckpt 5389" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Edge|Brave|Firefox|Vivaldi|Cent|Supermium|Cromite" , "Edge" )
		_LOG ( "ckpt 5390" )
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Edge" )
		_LOG ( "ckpt 5391" )
		If $CHANNEL = "Stable" Or $CHANNEL = "Beta" Or $CHANNEL = "Dev" Or $CHANNEL = "Canary" Then
			_LOG ( "ckpt 5392" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHANNEL , "|Stable|Beta|Dev|Canary" , $CHANNEL )
		Else
			_LOG ( "ckpt 5394" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHANNEL , "|Stable|Beta|Dev|Canary" , "Stable" )
			_LOG ( "ckpt 5395" )
			IniWrite ( $INIFILE , "Settings" , "Channel" , "Stable" )
		EndIf
		_LOG ( "ckpt 5397" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HX86 , $GUI_ENABLE )
		_LOG ( "ckpt 5398" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HCHANNEL , $GUI_ENABLE )
		_LOG ( "ckpt 5399" )
		$CHROMEEXE = "msedge.exe"
		_LOG ( "ckpt 5400" )
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\msedge.exe" )
		_LOG ( "ckpt 5401" )
		IniWrite ( $INIFILE , "Settings" , "Params" , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
		_LOG ( "ckpt 5402" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HPARAMS , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
		_LOG ( "ckpt 5403" )
		$CHROMEPATH = ".\App\" & $CHROMEEXE
		_LOG ( "ckpt 5404" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		_LOG ( "ckpt 5405" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
	ElseIf $ISBRAVEZIP = 1 Then
		; Brave ships a ZIP with brave.exe at the root. Same shape of bug as Chrome:
		; pass 1 found it, pass 2 had no branch and fell through to "not compatible".
		_LOG ( "ckpt 5409" )
		$LATEST = FileGetVersion ( $TEMPDIR & "\brave.exe" )
		_LOG ( "ckpt 5410" )
		If $LATEST = "" Then $LATEST = $LATESTCHROMEVER
	ElseIf $ISCHROME = 1 Or $ISCHROMIUM = 1 Then
		; Chrome for Testing and Chromium snapshots. The first pass already found the
		; folder and wrote the paths; this chain only knew the Omaha installer layout,
		; so every ZIP install ended in "not compatible".
		; Do not read the version off the extracted executable: it is a freshly written
		; 200 MB file and antivirus scans it on first access, which blocked for minutes.
		; The feed already said which version this is; the post-apply check confirms it.
		_LOG ( "ckpt 5418" )
		$LATEST = $LATESTCHROMEVER
	ElseIf $ISFIREFOX = 1 Then
		_LOG ( "ckpt 5420" )
		$LATEST = FileGetVersion ( $TEMPDIR & "\core\firefox.exe" )
		_LOG ( "ckpt 5421" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Edge|Brave|Firefox|Vivaldi|Cent|Supermium|Cromite" , "Firefox" )
		_LOG ( "ckpt 5422" )
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Firefox" )
		_LOG ( "ckpt 5423" )
		If $CHANNEL = "Release" Or $CHANNEL = "Esr" Or $CHANNEL = "Beta" Or $CHANNEL = "Dev" Or $CHANNEL = "Nightly" Then
			_LOG ( "ckpt 5424" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHANNEL , "|Release|Esr|Beta|Dev|Nightly" , $CHANNEL )
		Else
			_LOG ( "ckpt 5426" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHANNEL , "|Release|Esr|Beta|Dev|Nightly" , "Release" )
			_LOG ( "ckpt 5427" )
			IniWrite ( $INIFILE , "Settings" , "Channel" , "Release" )
		EndIf
		_LOG ( "ckpt 5429" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HCHANNEL , $GUI_ENABLE )
		_LOG ( "ckpt 5430" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HX86 , $GUI_ENABLE )
		_LOG ( "ckpt 5431" )
		$CHROMEEXE = "firefox.exe"
		_LOG ( "ckpt 5432" )
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\firefox.exe" )
		_LOG ( "ckpt 5433" )
		IniWrite ( $INIFILE , "Settings" , "Params" , "" )
		_LOG ( "ckpt 5434" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HPARAMS , "" )
		_LOG ( "ckpt 5435" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $GCAUTOSET , $GUI_UNCHECKED )
		_LOG ( "ckpt 5436" )
		IniWrite ( $INIFILE , "Settings" , "GreenChromeAuto" , 0 )
		_LOG ( "ckpt 5437" )
		$CHROMEPATH = ".\App\" & $CHROMEEXE
		_LOG ( "ckpt 5438" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		_LOG ( "ckpt 5439" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
	ElseIf $ISCENT = 1 Then
		_LOG ( "ckpt 5441" )
		$LATEST = FileGetVersion ( $TEMPDIR & "\Chrome-bin\chrome.exe" )
		_LOG ( "ckpt 5442" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Edge|Brave|Firefox|Vivaldi|Cent|Supermium|Cromite" , "Cent" )
		_LOG ( "ckpt 5443" )
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Cent" )
		_LOG ( "ckpt 5444" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHANNEL , "" )
		_LOG ( "ckpt 5445" )
		IniWrite ( $INIFILE , "Settings" , "Channel" , "" )
		_LOG ( "ckpt 5446" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		_LOG ( "ckpt 5447" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HX86 , $GUI_DISABLE )
		_LOG ( "ckpt 5448" )
		$CHROMEEXE = "chrome.exe"
		_LOG ( "ckpt 5449" )
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\chrome.exe" )
		_LOG ( "ckpt 5450" )
		IniWrite ( $INIFILE , "Settings" , "Params" , "" )
		_LOG ( "ckpt 5451" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HPARAMS , "" )
		_LOG ( "ckpt 5452" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $GCAUTOSET , $GUI_UNCHECKED )
		_LOG ( "ckpt 5453" )
		IniWrite ( $INIFILE , "Settings" , "GreenChromeAuto" , 0 )
		_LOG ( "ckpt 5454" )
		$CHROMEPATH = ".\App\" & $CHROMEEXE
		_LOG ( "ckpt 5455" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		_LOG ( "ckpt 5456" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
	ElseIf $ISCENTPRO = 1 Then
		_LOG ( "ckpt 5458" )
		$LATEST = FileGetVersion ( $TEMPDIR & "\chrome.exe" )
		_LOG ( "ckpt 5459" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Edge|Brave|Firefox|Vivaldi|Cent|Supermium|Cromite" , "Cent" )
		_LOG ( "ckpt 5460" )
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Cent" )
		_LOG ( "ckpt 5461" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHANNEL , "" )
		_LOG ( "ckpt 5462" )
		IniWrite ( $INIFILE , "Settings" , "Channel" , "" )
		_LOG ( "ckpt 5463" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		_LOG ( "ckpt 5464" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HX86 , $GUI_DISABLE )
		_LOG ( "ckpt 5465" )
		$CHROMEEXE = "chrome.exe"
		_LOG ( "ckpt 5466" )
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\chrome.exe" )
		_LOG ( "ckpt 5467" )
		IniWrite ( $INIFILE , "Settings" , "Params" , "" )
		_LOG ( "ckpt 5468" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HPARAMS , "" )
		_LOG ( "ckpt 5469" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $GCAUTOSET , $GUI_UNCHECKED )
		_LOG ( "ckpt 5470" )
		IniWrite ( $INIFILE , "Settings" , "GreenChromeAuto" , 0 )
		_LOG ( "ckpt 5471" )
		$CHROMEPATH = ".\App\" & $CHROMEEXE
		_LOG ( "ckpt 5472" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		_LOG ( "ckpt 5473" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
	ElseIf $ISVIVALDI = 1 Then
		_LOG ( "ckpt 5475" )
		$LATEST = FileGetVersion ( $TEMPDIR & "\Vivaldi-bin\vivaldi.exe" )
		_LOG ( "ckpt 5476" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Edge|Brave|Firefox|Vivaldi|Cent|Supermium|Cromite" , "Vivaldi" )
		_LOG ( "ckpt 5477" )
		IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Vivaldi" )
		_LOG ( "ckpt 5478" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHANNEL , "" )
		_LOG ( "ckpt 5479" )
		IniWrite ( $INIFILE , "Settings" , "Channel" , "" )
		_LOG ( "ckpt 5480" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
		_LOG ( "ckpt 5481" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HX86 , $GUI_DISABLE )
		_LOG ( "ckpt 5482" )
		$CHROMEEXE = "vivaldi.exe"
		_LOG ( "ckpt 5483" )
		IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\vivaldi.exe" )
		_LOG ( "ckpt 5484" )
		IniWrite ( $INIFILE , "Settings" , "Params" , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
		_LOG ( "ckpt 5485" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HPARAMS , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
		_LOG ( "ckpt 5486" )
		$CHROMEPATH = ".\App\" & $CHROMEEXE
		_LOG ( "ckpt 5487" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
		_LOG ( "ckpt 5488" )
		If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
	Else
		_LOG ( "ckpt 5490" )
		If FileExists ( $TEMPDIR & "\Chrome-bin\chrome.exe" ) Then
			_LOG ( "ckpt 5491" )
			$LATEST = FileGetVersion ( $TEMPDIR & "\Chrome-bin\chrome.exe" )
			_LOG ( "ckpt 5492" )
			$COMPANY = FileGetVersion ( $TEMPDIR & "\Chrome-bin\chrome.exe" , "CompanyName" )
			_LOG ( "ckpt 5493" )
			$DESCRIPTION = FileGetVersion ( $TEMPDIR & "\Chrome-bin\chrome.exe" , "FileDescription" )
			_LOG ( "ckpt 5494" )
			If StringInStr ( $COMPANY , "Google" , 2 ) Or StringInStr ( $DESCRIPTION , "Google" , 2 ) Then
				_LOG ( "ckpt 5495" )
				$ISCHROME = 1
				_LOG ( "ckpt 5496" )
				GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Edge|Brave|Firefox|Vivaldi|Cent|Supermium|Cromite" , "Chrome" )
				_LOG ( "ckpt 5497" )
				IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Chrome" )
				_LOG ( "ckpt 5498" )
				GUICtrlSetState ( $HCHANNEL , $GUI_ENABLE )
				_LOG ( "ckpt 5499" )
				If $CHANNEL = "Stable" Or $CHANNEL = "Beta" Or $CHANNEL = "Dev" Or $CHANNEL = "Canary" Then
					_LOG ( "ckpt 5500" )
					GUICtrlSetData ( $HCHANNEL , "|Stable|Beta|Dev|Canary" , $CHANNEL )
				Else
					_LOG ( "ckpt 5502" )
					GUICtrlSetData ( $HCHANNEL , "|Stable|Beta|Dev|Canary" , "Stable" )
					_LOG ( "ckpt 5503" )
					IniWrite ( $INIFILE , "Settings" , "Channel" , "Stable" )
				EndIf
			ElseIf StringInStr ( $COMPANY , "Chromium" , 2 ) Or StringInStr ( $DESCRIPTION , "Chromium" , 2 ) Then
				_LOG ( "ckpt 5506" )
				$ISCHROMIUM = 1
				_LOG ( "ckpt 5507" )
				GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Edge|Brave|Firefox|Vivaldi|Cent|Supermium|Cromite" , "Chromium" )
				_LOG ( "ckpt 5508" )
				IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Chromium" )
				_LOG ( "ckpt 5509" )
				GUICtrlSetData ( $HCHANNEL , "" )
				_LOG ( "ckpt 5510" )
				IniWrite ( $INIFILE , "Settings" , "Channel" , "" )
				_LOG ( "ckpt 5511" )
				GUICtrlSetState ( $HCHANNEL , $GUI_DISABLE )
			EndIf
			_LOG ( "ckpt 5513" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HX86 , $GUI_ENABLE )
			_LOG ( "ckpt 5514" )
			$CHROMEEXE = "chrome.exe"
			_LOG ( "ckpt 5515" )
			$CHROMEPATH = ".\App\" & $CHROMEEXE
			_LOG ( "ckpt 5516" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
			_LOG ( "ckpt 5517" )
			IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\chrome.exe" )
			_LOG ( "ckpt 5518" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HPARAMS , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
			_LOG ( "ckpt 5519" )
			IniWrite ( $INIFILE , "Settings" , "Params" , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
			_LOG ( "ckpt 5520" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCESYS & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
		ElseIf FileExists ( $TEMPDIR & "\Chrome-bin\brave.exe" ) Then
			_LOG ( "ckpt 5522" )
			$LATEST = FileGetVersion ( $TEMPDIR & "\Chrome-bin\brave.exe" )
			_LOG ( "ckpt 5523" )
			$ISBRAVE = 1
			_LOG ( "ckpt 5524" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HBROWSERTYPE , "|Chrome|Chromium|Edge|Brave|Firefox|Vivaldi|Cent|Supermium|Cromite" , "Brave" )
			_LOG ( "ckpt 5525" )
			IniWrite ( $INIFILE , "Settings" , "BrowserType" , "Brave" )
			_LOG ( "ckpt 5526" )
			If $CHANNEL = "Release" Or $CHANNEL = "Beta" Or $CHANNEL = "Dev" Or $CHANNEL = "Nightly" Then
				_LOG ( "ckpt 5527" )
				GUICtrlSetData ( $HCHANNEL , "|Release|Beta|Dev|Nightly" , $CHANNEL )
			Else
				_LOG ( "ckpt 5529" )
				GUICtrlSetData ( $HCHANNEL , "|Release|Beta|Dev|Nightly" , "Release" )
				_LOG ( "ckpt 5530" )
				IniWrite ( $INIFILE , "Settings" , "Channel" , "Release" )
			EndIf
			_LOG ( "ckpt 5532" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HX86 , $GUI_ENABLE )
			_LOG ( "ckpt 5533" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetState ( $HCHANNEL , $GUI_ENABLE )
			_LOG ( "ckpt 5534" )
			$CHROMEEXE = "brave.exe"
			_LOG ( "ckpt 5535" )
			IniWrite ( $INIFILE , "Settings" , "ChromePath" , ".\App\brave.exe" )
			_LOG ( "ckpt 5536" )
			IniWrite ( $INIFILE , "Settings" , "Params" , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
			_LOG ( "ckpt 5537" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HPARAMS , "--with-greenchrome --disable-features=RendererCodeIntegrity --test-type --no-first-run --no-default-browser-check" )
			_LOG ( "ckpt 5538" )
			$CHROMEPATH = ".\App\" & $CHROMEEXE
			_LOG ( "ckpt 5539" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMEPATH , $CHROMEPATH )
			_LOG ( "ckpt 5540" )
			If IsHWnd ( $HSETTINGS ) Then GUICtrlSetData ( $HCHROMESOURCE , "|" & $GUANFANG & "|" & $LANGCHROMESOURCEINSTALLER , $CHROMESOURCE )
		Else
			_LOG ( "ckpt 5542" )
			_INSTALLFAIL ( LANG ( "Update" , "NotAdapted" , "The program is not compatible, please manually decompress and install!" )  )
			_LOG ( "ckpt 5543" )
			DirRemove ( $TEMPDIR , 1 )
			_LOG ( "ckpt 5544" )
			Return SetError ( 1 , 0 , 0 )
		EndIf
	EndIf
	_LOG ( "ckpt 5547" )
	If Not $LATEST Then
		_LOG ( "ckpt 5548" )
		$SEARCH = FileFindFirstFile ( "*.*" )
		_LOG ( "ckpt 5549" )
		While 1
			_LOG ( "ckpt 5550" )
			$FILE = FileFindNextFile ( $SEARCH )
			_LOG ( "ckpt 5551" )
			If @error Then ExitLoop
			_LOG ( "ckpt 5552" )
			If StringRegExp ( $FILE , "^[\d\.]+\.[\d\.]+$" ) Then
				_LOG ( "ckpt 5553" )
				$LATEST = $FILE
				_LOG ( "ckpt 5554" )
				ExitLoop
			EndIf
		WEnd
		_LOG ( "ckpt 5557" )
		FileClose ( $SEARCH )
	EndIf
	_LOG ( "install: detection pass 2 done, staging" )
	; A first install has no browser folder yet. Every branch below moves into
	; <browser>\~updated, and DirMove fails when the parent does not exist - which is
	; exactly the fresh-folder case, and it used to fail silently.
	If Not FileExists ( $CHROMEDIR ) Then DirCreate ( $CHROMEDIR )
	_LOG ( "install: detection pass 1 done" )
	If $ISEDGE = 1 Then
		If Not FileExists ( $TEMPDIR & "\Chrome-bin\" & $LATEST & "\msedge.exe" ) Or Not FileExists ( $TEMPDIR & "\Chrome-bin\" & $LATEST & "\msedge.dll" ) Then
			_INSTALLFAIL ( LANG ( "Update" , "ExtractEdgeFailed" , "Failed to extract MicroSoft Edge program files!" )  )
			DirRemove ( $TEMPDIR , 1 )
			Return SetError ( 1 , 0 , 0 )
		Else
			$BROWSERTYPE = "Edge"
			DirRemove ( $CHROMEDIR & "\~updated" , 1 )
			If Not DirMove ( $TEMPDIR & "\Chrome-bin\" & $LATEST , $CHROMEDIR & "\~updated" , 1 ) Then
				_LOG ( "staging move failed: " & $TEMPDIR )
			EndIf
		EndIf
	ElseIf $ISVIVALDI = 1 Then
		If Not FileExists ( $TEMPDIR & "\Vivaldi-bin\vivaldi.exe" ) Then
			_INSTALLFAIL ( LANG ( "Update" , "ExtractVivaldiFailed" , "Failed to extract Vivaldi program files!" )  )
			DirRemove ( $TEMPDIR , 1 )
			Return SetError ( 1 , 0 , 0 )
		Else
			$BROWSERTYPE = "Vivaldi"
			FileMove ( $TEMPDIR & "\Vivaldi-bin\*.*" , $TEMPDIR & "\Vivaldi-bin\" & $LATEST & "\" , 9 )
			DirRemove ( $CHROMEDIR & "\~updated" , 1 )
			If Not DirMove ( $TEMPDIR & "\Vivaldi-bin\" & $LATEST , $CHROMEDIR & "\~updated" , 1 ) Then
				_LOG ( "staging move failed: " & $TEMPDIR )
			EndIf
		EndIf
	ElseIf $ISFIREFOX = 1 Then
		If Not FileExists ( $TEMPDIR & "\core\firefox.exe" ) Then
			_INSTALLFAIL ( LANG ( "Update" , "ExtractFirefoxFailed" , "Failed to extract Firefox program files!" )  )
			DirRemove ( $TEMPDIR , 1 )
			Return SetError ( 1 , 0 , 0 )
		Else
			$BROWSERTYPE = "Firefox"
			DirRemove ( $CHROMEDIR & "\~updated" , 1 )
			If Not DirMove ( $TEMPDIR & "\core\" , $CHROMEDIR & "\~updated" , 1 ) Then
				_LOG ( "staging move failed: " & $TEMPDIR )
			EndIf
		EndIf
	ElseIf $ISCENT = 1 Then
		If Not FileExists ( $TEMPDIR & "\Chrome-bin\safemode.bat" ) Then
			_INSTALLFAIL ( LANG ( "Update" , "ExtractCentFailed" , "Failed to extract Cent program files!" )  )
			DirRemove ( $TEMPDIR , 1 )
			Return SetError ( 1 , 0 , 0 )
		Else
			$BROWSERTYPE = "Cent"
			FileMove ( $TEMPDIR & "\Chrome-bin\*.*" , $TEMPDIR & "\Chrome-bin\" & $LATEST & "\" , 9 )
			DirRemove ( $CHROMEDIR & "\~updated" , 1 )
			If Not DirMove ( $TEMPDIR & "\Chrome-bin\" & $LATEST , $CHROMEDIR & "\~updated" , 1 ) Then
				_LOG ( "staging move failed: " & $TEMPDIR )
			EndIf
		EndIf
	ElseIf $ISCENTPRO = 1 Then
		If Not FileExists ( $TEMPDIR & "\safemode.bat" ) Then
			_INSTALLFAIL ( LANG ( "Update" , "ExtractCentFailed" , "Failed to extract Cent program files!" )  )
			DirRemove ( $TEMPDIR , 1 )
			Return SetError ( 1 , 0 , 0 )
		Else
			$BROWSERTYPE = "Cent"
			FileMove ( $TEMPDIR & "\*.*" , $TEMPDIR & "\" & $LATEST & "\" , 9 )
			DirRemove ( $CHROMEDIR & "\~updated" , 1 )
			If Not DirMove ( $TEMPDIR & "\" & $LATEST , $CHROMEDIR & "\~updated" , 1 ) Then
				_LOG ( "staging move failed: " & $TEMPDIR )
			EndIf
		EndIf
	ElseIf $ISBRAVEZIP = 1 Then
		$BROWSERTYPE = "Brave"
		DirRemove ( $CHROMEDIR & "\~updated" , 1 )
		DirCreate ( $CHROMEDIR & "\~updated" )
		_MOVETEMPCONTENTS ( $TEMPDIR , $CHROMEDIR & "\~updated" )
	ElseIf $ISBRAVE = 1 Then
		If Not FileExists ( $TEMPDIR & "\Chrome-bin\brave.exe" ) Then
			_INSTALLFAIL ( LANG ( "Update" , "ExtractBraveFailed" , "Failed to extract Brave program files!" )  )
			DirRemove ( $TEMPDIR , 1 )
			Return SetError ( 1 , 0 , 0 )
		Else
			$BROWSERTYPE = "Brave"
			FileMove ( $TEMPDIR & "\Chrome-bin\*.*" , $TEMPDIR & "\Chrome-bin\" & $LATEST & "\" , 9 )
			DirRemove ( $CHROMEDIR & "\~updated" , 1 )
			If Not DirMove ( $TEMPDIR & "\Chrome-bin\" & $LATEST , $CHROMEDIR & "\~updated" , 1 ) Then
				_LOG ( "staging move failed: " & $TEMPDIR )
			EndIf
		EndIf
	ElseIf _FINDBROWSEREXE ( $TEMPDIR , "chrome.exe" ) <> "" Then
		$CFTDIR = _FINDBROWSEREXE ( $TEMPDIR , "chrome.exe" )
		If $ISCHROMIUM = 1 Then
			$BROWSERTYPE = "Chromium"
		Else
			$BROWSERTYPE = "Chrome"
		EndIf
		DirRemove ( $CHROMEDIR & "\~updated" , 1 )
		If Not DirMove ( $TEMPDIR & "\" & $CFTDIR , $CHROMEDIR & "\~updated" , 1 ) Then
			_LOG ( "could not move " & $CFTDIR & " into " & $CHROMEDIR & "\~updated" )
		EndIf
	Else
		If Not FileExists ( $TEMPDIR & "\Chrome-bin\chrome.exe" ) Then
			If $ISCHROME = 1 Then
				_INSTALLFAIL ( LANG ( "Update" , "ExtractChromeFailed" , "Failed to extract Google Chrome program files!" )  )
			ElseIf $ISCHROMIUM = 1 Then
				_INSTALLFAIL ( LANG ( "Update" , "ExtractChromiumFailed" , "Failed to extract Chromium program files!" )  )
			EndIf
			DirRemove ( $TEMPDIR , 1 )
			Return SetError ( 1 , 0 , 0 )
		Else
			If $ISCHROME = 1 Then
				$BROWSERTYPE = "Chrome"
			ElseIf $ISCHROMIUM = 1 Then
				$BROWSERTYPE = "Chromium"
			EndIf
			FileMove ( $TEMPDIR & "\Chrome-bin\*.*" , $TEMPDIR & "\Chrome-bin\" & $LATEST & "\" , 9 )
			DirRemove ( $CHROMEDIR & "\~updated" , 1 )
			If Not DirMove ( $TEMPDIR & "\Chrome-bin\" & $LATEST , $CHROMEDIR & "\~updated" , 1 ) Then
				_LOG ( "staging move failed: " & $TEMPDIR )
			EndIf
		EndIf
	EndIf
	$ISCHROME = 0
	$ISCHROMIUM = 0
	$ISEDGE = 0
	$ISVIVALDI = 0
	$ISBRAVE = 0
	$ISBRAVEZIP = 0
	$ISFIREFOX = 0
	$ISCENT = 0
	$ISCENTPRO = 0
	; A3: the vendor feed can serve a stale or wrong package. Compare and log,
	; but do not block - a mismatch is worth knowing about, not worth bricking on.
	If FileExists ( $CHROMEDIR & "\~updated\" & $CHROMEEXE ) Then
		$SUNPACKED = FileGetVersion ( $CHROMEDIR & "\~updated\" & $CHROMEEXE )
		If $SUNPACKED <> "" And $LATESTCHROMEVER <> "" And $SUNPACKED <> $LATESTCHROMEVER Then
			_LOG ( "version mismatch: requested " & $LATESTCHROMEVER & ", unpacked " & $SUNPACKED )
		Else
			_LOG ( "unpacked " & $SUNPACKED & " ok" )
		EndIf
	EndIf
	$LANGUPDATECLOSECHROME = LANG ( "Update" , "UpdateCloseChrome" , "Do you want to close Browser to finish the update?\nClick ""Yes"" to close Browser and apply the update, or ""No"" to delay to next startup." )
	$CHROMEISRUNNING = CHROMEISRUNNING ( $CHROMEPATH , StringFormat ( $LANGUPDATECLOSECHROME , 0 ) )
	If $CHROMEISRUNNING Then Return
	Return APPLYUPDATE ( )
EndFunc
Func APPLYUPDATE ( )
	; Never copy a half-extracted tree over a working browser.
	Local $SAPPLYOK = FileExists ( $CHROMEDIR & "\~updated" )
	If $SAPPLYOK And $CHROMEEXE <> "" Then
		$SAPPLYOK = FileExists ( $CHROMEDIR & "\~updated\" & $CHROMEEXE )
	EndIf
	If Not $SAPPLYOK Then
		_LOG ( "apply refused: incomplete tree for " & $CHROMEEXE )
		_SHOWERROR ( LANG ( "Update" , "ApplyIncomplete" , "The extracted update is incomplete. This update was cancelled and your browser was not touched." ) , 64 )
		If FileExists ( $CHROMEDIR & "\~updated" ) Then DirRemove ( $CHROMEDIR & "\~updated" , 1 )
		If FileExists ( $CHROMEDIR & "\~update" ) Then DirRemove ( $CHROMEDIR & "\~update" , 1 )
		ENDUPDATE ( )
		Return ""
	EndIf
	$LANGAPPLYUPDATE = LANG ( "Update" , "ApplyUpdate" , "Applying Browser update" )
	If IsHWnd ( $HSETTINGS ) Then
		_SETSTATUS ( $LANGAPPLYUPDATE & " ..." )
	ElseIf @TrayIconVisible Then
		TrayTip ( "MyBrowser" , $LANGAPPLYUPDATE & " ..." , 5 , 1 )
	EndIf
	_LOG ( "install: staged, applying the swap" )
	; B1/B2: three renames instead of a copy over the live folder. Each step is
	; reversible, and the working build is not destroyed until the new one lands.
	Local $SNEWDIR = $CHROMEDIR & ".new"
	Local $SOLDDIR = $CHROMEDIR & ".old"
	Local $SBADDIR = $CHROMEDIR & ".bad"
	Local $SSWAPOK = 0
	Local $SAPPDIR = StringLower ( FULLPATH ( $CHROMEDIR ) )
	Local $SPROFABS = StringLower ( FULLPATH ( $USERDATADIR ) )
	If $SPROFABS <> "" And StringLeft ( $SPROFABS , StringLen ( $SAPPDIR ) ) = $SAPPDIR Then
		_LOG ( "atomic swap skipped: the profile folder is inside the browser folder" )
	ElseIf $SAPPDIR = StringLower ( @ScriptDir ) Then
		_LOG ( "atomic swap skipped: the browser folder is the app folder" )
	Else
		If FileExists ( $SNEWDIR ) Then DirRemove ( $SNEWDIR , 1 )
		If FileExists ( $SOLDDIR ) Then DirRemove ( $SOLDDIR , 1 )
		If DirMove ( $CHROMEDIR & "\~updated" , $SNEWDIR , 1 ) Then
			If DirMove ( $CHROMEDIR , $SOLDDIR , 1 ) Then
				If DirMove ( $SNEWDIR , $CHROMEDIR , 1 ) Then
					$SSWAPOK = 1
					_LOG ( "atomic swap applied" )
				Else
					DirMove ( $SOLDDIR , $CHROMEDIR , 1 )
					_LOG ( "atomic swap failed on step 3, old build restored" )
				EndIf
			Else
				DirMove ( $SNEWDIR , $CHROMEDIR & "\~updated" , 1 )
				_LOG ( "atomic swap failed on step 2" )
			EndIf
		Else
			_LOG ( "atomic swap failed on step 1" )
		EndIf
	EndIf
	If Not $SSWAPOK Then
		If FileExists ( $CHROMEDIR & "\~updated" ) Then
			FileMove ( $CHROMEDIR & "\~updated\*.*" , $CHROMEDIR , 9 )
			DirCopy ( $CHROMEDIR & "\~updated" , $CHROMEDIR , 1 )
		EndIf
	EndIf
	; B2: verify the build that actually landed, and put the old one back if not.
	If $SSWAPOK And $CHROMEEXE <> "" And $LATESTCHROMEVER <> "" Then
		Local $SPOSTVER = FileGetVersion ( $CHROMEDIR & "\" & $CHROMEEXE )
		If $SPOSTVER <> "" And $SPOSTVER <> $LATESTCHROMEVER Then
			_LOG ( "post-apply check failed: " & $SPOSTVER & " vs " & $LATESTCHROMEVER )
			If FileExists ( $SBADDIR ) Then DirRemove ( $SBADDIR , 1 )
			If DirMove ( $CHROMEDIR , $SBADDIR , 1 ) Then
				If DirMove ( $SOLDDIR , $CHROMEDIR , 1 ) Then
					_LOG ( "rolled back to the previous build" )
				Else
					_LOG ( "rollback move failed; previous build left at " & $SOLDDIR )
				EndIf
			EndIf
			If FileExists ( $SBADDIR ) Then DirRemove ( $SBADDIR , 1 )
		EndIf
	EndIf
	If FileExists ( $SOLDDIR ) Then DirRemove ( $SOLDDIR , 1 )
	Local $CHROMEDLL = $CHROMEDIR & "\chrome.dll"
	$CHROMEFILEVERSION = FileGetVersion ( $CHROMEDLL , "FileVersion" )
	Local $EDGEDLL = $CHROMEDIR & "\msedge.dll"
	$EDGEFILEVERSION = FileGetVersion ( $EDGEDLL , "FileVersion" )
	Local $VIVALDIDLL = $CHROMEDIR & "\vivaldi.dll"
	$VIVALDIFILEVERSION = FileGetVersion ( $VIVALDIDLL , "FileVersion" )
	Local $FIREFOXDLL = $CHROMEDIR & "\firefox.exe"
	$FIREFOXFILEVERSION = FileGetVersion ( $FIREFOXDLL , "FileVersion" )
	Local $BRAVEDLL = $CHROMEDIR & "\brave.exe"
	$BRAVEFILEVERSION = FileGetVersion ( $BRAVEDLL , "FileVersion" )
	If IsHWnd ( $HSETTINGS ) Then
		If StringInStr ( $BROWSERTYPE , "Edge" ) Then
			GUICtrlSetData ( $HCURRENTVER , $EDGEFILEVERSION )
		ElseIf StringInStr ( $BROWSERTYPE , "Vivaldi" ) Then
			GUICtrlSetData ( $HCURRENTVER , $VIVALDIFILEVERSION )
		ElseIf StringInStr ( $BROWSERTYPE , "Firefox" ) Then
			GUICtrlSetData ( $HCURRENTVER , $FIREFOXFILEVERSION )
		ElseIf StringInStr ( $BROWSERTYPE , "Brave" ) Then
			GUICtrlSetData ( $HCURRENTVER , $BRAVEFILEVERSION )
		Else
			GUICtrlSetData ( $HCURRENTVER , $CHROMEFILEVERSION )
		EndIf
	EndIf
	If StringInStr ( $BROWSERTYPE , "Edge" ) Then
		GUICtrlSetData ( $HLATESTCHROMEVER , $EDGEFILEVERSION )
	ElseIf StringInStr ( $BROWSERTYPE , "Vivaldi" ) Then
		GUICtrlSetData ( $HLATESTCHROMEVER , StringFormat ( LANG ( "GUI" , "VivaldiDownloadUrl" , "Vivaldi download address" ) ) )
	ElseIf StringInStr ( $BROWSERTYPE , "Firefox" ) Then
		GUICtrlSetData ( $HLATESTCHROMEVER , StringFormat ( LANG ( "GUI" , "FirefoxDownloadUrl" , "Firefox download address" ) ) )
	ElseIf StringInStr ( $BROWSERTYPE , "Brave" ) Then
		GUICtrlSetData ( $HLATESTCHROMEVER , $BRAVEFILEVERSION )
	ElseIf StringInStr ( $BROWSERTYPE , "Cent" ) Then
		GUICtrlSetData ( $HLATESTCHROMEVER , StringFormat ( LANG ( "GUI" , "CentDownloadUrl" , "Cent download address" ) ) )
	Else
		GUICtrlSetData ( $HLATESTCHROMEVER , $CHROMEFILEVERSION )
	EndIf
	If FileExists ( $CHROMEDIR & "\msedge.dll" ) Then
		$LANGUPDATEDTO = LANG ( "Update" , "EdgeUpdatedTo" , "MicroSoft Edge browser has been updated!" )
		MsgBox ( 64 , "MyBrowser" , StringFormat ( $LANGUPDATEDTO , $EDGEFILEVERSION ) , 0 , $HSETTINGS )
	ElseIf FileExists ( $CHROMEDIR & "\vivaldi.dll" ) Then
		$LANGUPDATEDTO = LANG ( "Update" , "VivaldiUpdatedTo" , "Vivaldi browser has been updated to %s!" )
		MsgBox ( 64 , "MyBrowser" , StringFormat ( $LANGUPDATEDTO , $VIVALDIFILEVERSION ) , 0 , $HSETTINGS )
	ElseIf FileExists ( $CHROMEDIR & "\firefox.exe" ) Then
		$LANGUPDATEDTO = LANG ( "Update" , "FirefoxUpdatedTo" , "Firefox browser has been updated to %s!" )
		MsgBox ( 64 , "MyBrowser" , StringFormat ( $LANGUPDATEDTO , $FIREFOXFILEVERSION ) , 0 , $HSETTINGS )
	ElseIf FileExists ( $CHROMEDIR & "\brave.exe" ) Then
		$LANGUPDATEDTO = LANG ( "Update" , "BraveUpdatedTo" , "Brave browser has been updated to %s!" )
		MsgBox ( 64 , "MyBrowser" , StringFormat ( $LANGUPDATEDTO , $BRAVEFILEVERSION ) , 0 , $HSETTINGS )
	ElseIf FileExists ( $CHROMEDIR & "\safemode.bat" ) Then
		$LANGUPDATEDTO = LANG ( "Update" , "CentUpdatedTo" , "Cent browser has been updated to %s!" )
		MsgBox ( 64 , "MyBrowser" , StringFormat ( $LANGUPDATEDTO , $CHROMEFILEVERSION ) , 0 , $HSETTINGS )
	Else
		Local $COMPANY = FileGetVersion ( $CHROMEDIR & "\" & $CHROMEEXE , "CompanyName" )
		Local $DESCRIPTION = FileGetVersion ( $CHROMEDIR & "\" & $CHROMEEXE , "FileDescription" )
		If StringInStr ( $COMPANY , "Google" , 2 ) Or StringInStr ( $DESCRIPTION , "Google" , 2 ) Then
			$LANGUPDATEDTO = LANG ( "Update" , "ChromeUpdatedTo" , "Google Chrome Browser has been updated to %s !" )
		ElseIf StringInStr ( $COMPANY , "Chromium" , 2 ) Or StringInStr ( $DESCRIPTION , "Chromium" , 2 ) Then
			$LANGUPDATEDTO = LANG ( "Update" , "ChromiumUpdatedTo" , "Chromium Browser has been updated to %s !" )
		Else
			$LANGUPDATEDTO = LANG ( "Update" , "ChromiumUpdatedTo" , "Chromium Browser has been updated to %s !" )
		EndIf
		MsgBox ( 64 , "MyBrowser" , StringFormat ( $LANGUPDATEDTO , $CHROMEFILEVERSION ) , 0 , $HSETTINGS )
	EndIf
	DirRemove ( $CHROMEDIR & "\~updated" , 1 )
	If FileExists ( $CHROMEDIR & "\~update" ) Then DirRemove ( $CHROMEDIR & "\~update" , 1 )
	If FileExists ( $CHROMEDIR & "\7z.exe" ) Then FileDelete ( $CHROMEDIR & "\7z.exe" )
	If FileExists ( $CHROMEDIR & "\7z.dll" ) Then FileDelete ( $CHROMEDIR & "\7z.dll" )
	If IniRead ( $INIFILE , "Settings" , "GreenChromeAuto" , "" ) = 1 Then
		$GREENCHROMEDLL = $CHROMEDIR & "\GreenChrome.dll"
		$GREENCHROMEINI = $CHROMEDIR & "\GreenChrome.ini"
		$SETDLL = $CHROMEDIR & "\setdll.exe"
		If FileExists ( $GREENCHROMEDLL ) Then FileDelete ( $GREENCHROMEDLL )
		FileInstall ( "GreenChrome.dll" , $GREENCHROMEDLL , 1 )
		If Not FileExists ( $SETDLL ) Then FileInstall ( "setdll.exe" , $SETDLL , 1 )
		If Not FileExists ( $GREENCHROMEINI ) Then FileInstall ( "GreenChrome.ini" , $GREENCHROMEINI , 1 )
		$CMD = "cd /d """ & $CHROMEDIR & """ && setdll /d:GreenChrome.dll " & $CHROMEEXE
		Run ( @ComSpec & " /c " & $CMD , "" , @SW_HIDE )
		Sleep ( 1000 )
		If FileExists ( $CHROMEDIR & "\" & $CHROMEEXE & "~" ) Then
			If ProcessExists ( """" & $CHROMEEXE & """" ) Then
				MsgBox ( 0 , "MyBrowser" , $INJECTGC1 , 0 , $HSETTINGS )
			Else
				MsgBox ( 0 , "MyBrowser" , $INJECTGC2 , 0 , $HSETTINGS )
			EndIf
			FileDelete ( $CHROMEDIR & "\" & $CHROMEEXE & "~" )
			IniWrite ( $INIFILE , "Settings" , "GreenChrome" , 1 )
			GUICtrlSetData ( $SETGC , LANG ( "GUI" , "setgcoff" , "Detach GreenChrome" ) )
			GUICtrlSetTip ( $SETGC , LANG ( "GUI" , "setgcoffTips" , "Detach and delete GreenChrome" ) )
			GUICtrlSetState ( $GCSETTING , $GUI_ENABLE )
			GUICtrlSetState ( $SETCPP , $GUI_DISABLE )
			GUICtrlSetState ( $CPPAUTOSET , $GUI_DISABLE )
		ElseIf FileExists ( $CHROMEDIR & "\" & $CHROMEEXE & "#" ) Then
			If FileExists ( $GREENCHROMEDLL ) Then FileDelete ( $GREENCHROMEDLL )
			If FileExists ( $SETDLL ) Then FileDelete ( $SETDLL )
			FileInstall ( "GreenChrome64.dll" , $GREENCHROMEDLL , 1 )
			FileInstall ( "setdll64.exe" , $SETDLL , 1 )
			If Not FileExists ( $GREENCHROMEINI ) Then FileInstall ( "GreenChrome.ini" , $GREENCHROMEINI , 1 )
			$CMD = "cd /d """ & $CHROMEDIR & """ && setdll /d:GreenChrome.dll " & $CHROMEEXE
			Run ( @ComSpec & " /c " & $CMD , "" , @SW_HIDE )
			Sleep ( 1000 )
			If FileExists ( $CHROMEDIR & "\" & $CHROMEEXE & "~" ) Then
				If ProcessExists ( """" & $CHROMEEXE & """" ) Then
					MsgBox ( 0 , "MyBrowser" , $INJECTGC1 , 0 , $HSETTINGS )
				Else
					MsgBox ( 0 , "MyBrowser" , $INJECTGC2 , 0 , $HSETTINGS )
				EndIf
				FileDelete ( $CHROMEDIR & "\" & $CHROMEEXE & "~" )
				IniWrite ( $INIFILE , "Settings" , "GreenChrome" , 1 )
				GUICtrlSetData ( $SETGC , LANG ( "GUI" , "setgcoff" , "Detach GreenChrome" ) )
				GUICtrlSetTip ( $SETGC , LANG ( "GUI" , "setgcoffTips" , "Detach and delete GreenChrome" ) )
				GUICtrlSetState ( $GCSETTING , $GUI_ENABLE )
			ElseIf FileExists ( $CHROMEDIR & "\" & $CHROMEEXE & "#" ) Then
				If Not ProcessExists ( """" & $CHROMEEXE & """" ) Then FileDelete ( $CHROMEDIR & "\" & $CHROMEEXE & "#" )
			EndIf
		EndIf
		FileDelete ( $SETDLL )
	ElseIf IniRead ( $INIFILE , "Settings" , "ChromePlusPlusAuto" , "" ) = 1 Then
		$CHROMEPLUSPLUSDLL = $CHROMEDIR & "\Chrome++.dll"
		$CHROMEPLUSPLUSINI = $CHROMEDIR & "\Chrome++.ini"
		$SETDLL = $CHROMEDIR & "\setdll.exe"
		If IniRead ( $INIFILE , "Settings" , "x86" , "" ) = 1 Then
			If FileExists ( $CHROMEPLUSPLUSDLL ) Then FileDelete ( $CHROMEPLUSPLUSDLL )
			If Not FileExists ( $SETDLL ) Then FileInstall ( "setdll.exe" , $SETDLL , 1 )
		ElseIf IniRead ( $INIFILE , "Settings" , "x86" , "" ) = 0 Then
			If FileExists ( $CHROMEPLUSPLUSDLL ) Then FileDelete ( $CHROMEPLUSPLUSDLL )
			If Not FileExists ( $SETDLL ) Then FileInstall ( "setdll64.exe" , $SETDLL , 1 )
		EndIf
		$CMD = "cd /d """ & $CHROMEDIR & """ && setdll /d:Chrome++.dll " & $CHROMEEXE
		Run ( @ComSpec & " /c " & $CMD , "" , @SW_HIDE )
		Sleep ( 1000 )
		If FileExists ( $CHROMEDIR & "\" & $CHROMEEXE & "~" ) Then
			If ProcessExists ( """" & $CHROMEEXE & """" ) Then
				MsgBox ( 0 , "MyBrowser" , $INJECTCPP1 , 0 , $HSETTINGS )
			Else
				MsgBox ( 0 , "MyBrowser" , $INJECTCPP2 , 0 , $HSETTINGS )
			EndIf
			FileDelete ( $CHROMEDIR & "\" & $CHROMEEXE & "~" )
			IniWrite ( $INIFILE , "Settings" , "ChromePlusPlus" , 1 )
			GUICtrlSetState ( $CPPSETTINGTIPS , $GUI_ENABLE )
			GUICtrlSetState ( $SETGC , $GUI_DISABLE )
			GUICtrlSetState ( $GCAUTOSET , $GUI_DISABLE )
		EndIf
		If FileExists ( $CHROMEDIR & "\" & $CHROMEEXE & "#" ) Then
			If Not ProcessExists ( """" & $CHROMEEXE & """" ) Then FileDelete ( $CHROMEDIR & "\" & $CHROMEEXE & "#" )
			FileDelete ( $CHROMEPLUSPLUSDLL )
			FileDelete ( $CHROMEPLUSPLUSINI )
			MsgBox ( 64 , "MyBrowser" , $INJECTCPP3 , 0 , $HSETTINGS )
		EndIf
		FileDelete ( $SETDLL )
	EndIf
	$MSG = MsgBox ( 64 + 4 , "MyBrowser" , $BROWSERTYPE & LANG ( "Update" , "IfCreateChromeShortcut" , "Whether to create a shortcut to the desktop(Does not support Chinese paths)" ) , 0 , $HSETTINGS )
	If $MSG = 6 Then
		CREATECHROMESHORTCUT ( )
	EndIf
	Return $CHROMEFILEVERSION
EndFunc
Func TRAYTIPPROGRESS ( )
	$TRAYTIPPROGRESS = 1
EndFunc
Func ENDUPDATE ( )
	If ProcessExists ( $ITHREADPID ) Then
		_KILLTHREAD ( $ITHREADPID )
		; B6: the worker may still hold the partial file open. Wait for it to go before
		; deleting, or the delete silently fails and the folder lingers.
		Local $IWAIT = 0
		While ProcessExists ( $ITHREADPID ) And $IWAIT < 30
			Sleep ( 100 )
			$IWAIT += 1
		WEnd
	EndIf
	If Not CHROMEISUPDATING ( $CHROMEDIR ) Then
		Local $TEMPDIR = @ScriptDir & "\Temp\~update\"
		If FileExists ( $TEMPDIR ) Then
			$CMD = "del /s /f /q """ & $TEMPDIR & "*.*"" && rd /s /q """ & $TEMPDIR & """"
			If Not Run ( @ComSpec & " /c " & $CMD , "" , @SW_HIDE ) Then
				MsgBox ( 0 , "Error" , LANG ( "Update" , "DeleteFail" , "Failed to delete ""~update"" folder." ) )
			EndIf
		EndIf
	EndIf
	If IsHWnd ( $HSETTINGS ) Then
		GUICtrlSetData ( $HCHECKUPDATE , LANG ( "GUI" , "UpdateNow" , "Update Now" ) )
		GUICtrlSetState ( $HSETTINGSOK , $GUI_ENABLE )
		GUICtrlSetState ( $HSETTINGSAPPLY , $GUI_ENABLE )
		If GUICtrlRead ( $SETGC ) = StringFormat ( LANG ( "GUI" , "setgcoff" , "Detach GreenChrome" ) ) Then
			GUICtrlSetState ( $SETGC , $GUI_ENABLE )
		EndIf
		$LANGSETTINGSTIPS = StringFormat ( LANG ( "GUI" , "SettingsTips" , "Double click ""%s.vbs"" will show this window again" ) , $APPNAME )
		_SETSTATUS ( $LANGSETTINGSTIPS )
	EndIf
	$ISUPDATING = 0
EndFunc
Func EXITAPP ( )
	If $ISUPDATING Then
		Local $MSG = MsgBox ( 292 , "MyBrowser" , StringFormat ( LANG ( "Update" , "ExitConfirm" , "Browser is updating!\nDo you want to cancel the update and exit this program?" ) ) , 0 , $HSETTINGS )
		If $MSG = 7 Then Return
		ENDUPDATE ( )
	ElseIf ProcessExists ( $ITHREADPID ) Then
		_KILLTHREAD ( $ITHREADPID )
	EndIf
	Exit
EndFunc
Func SPLITPATH ( $PATH , ByRef $DIR , ByRef $FILE )
	Local $POS = StringInStr ( $PATH , "\" , 0 , - 1 )
	If $POS = 0 Then
		$DIR = "."
		$FILE = $PATH
	Else
		$DIR = StringLeft ( $PATH , $POS - 1 )
		$FILE = StringMid ( $PATH , $POS + 1 )
	EndIf
EndFunc
Func FIREFOXSPLITPATH ( $PATH , ByRef $DIR , ByRef $FILE , $SPLITER = "\" )
	Local $POS = StringInStr ( $PATH , $SPLITER , 0 , - 1 )
	If $POS = 0 Then
		$DIR = "."
		$FILE = $PATH
	Else
		$DIR = StringLeft ( $PATH , $POS - 1 )
		$FILE = StringMid ( $PATH , $POS + 1 )
	EndIf
EndFunc
Func RELATIVEPATH ( $PATH )
	If $PATH = "" Then Return $PATH
	If StringLeft ( $PATH , 1 ) = "%" Then Return $PATH
	If Not StringInStr ( $PATH , ":" ) And StringLeft ( $PATH , 2 ) <> "\" Then Return $PATH
	If StringLeft ( @ScriptDir , 3 ) <> StringLeft ( $PATH , 3 ) Then Return $PATH
	If StringRight ( $PATH , 1 ) <> "\" Then $PATH &= "\"
	Local $R = ".\"
	Local $POS , $DIR = @ScriptDir & "\"
	; The original loop had no cap and never returned on some inputs, which froze the
	; install. Same algorithm, bounded.
	Local $IGUARD = 0
	While 1
		$IGUARD += 1
		If $IGUARD > 64 Then ExitLoop
		$PATH = StringReplace ( $PATH , $DIR , $R )
		If @extended Then ExitLoop
		$POS = StringInStr ( $DIR , "\" , 0 , - 2 )
		If $POS = 0 Then ExitLoop
		$DIR = StringLeft ( $DIR , $POS )
		If StringLeft ( $R , 2 ) = ".\" Then
			$R = "..\"
		Else
			$R = "..\" & $R
		EndIf
	WEnd
	If StringRight ( $PATH , 1 ) = "\" Then $PATH = StringTrimRight ( $PATH , 1 )
	Return $PATH
EndFunc
Func FULLPATH ( $PATH )
	If $PATH = "" Then Return $PATH
	If StringLeft ( $PATH , 1 ) = "%" Then Return $PATH
	If StringInStr ( $PATH , ":\" ) Or StringLeft ( $PATH , 2 ) = "\\" Then Return $PATH
	If StringRight ( $PATH , 1 ) <> "\" Then $PATH &= "\"
	Local $DIR = @ScriptDir
	If StringLeft ( $PATH , 2 ) = ".\" Then
		$PATH = StringReplace ( $PATH , "." , $DIR , 1 )
	ElseIf StringLeft ( $PATH , 3 ) <> "..\" Then
		$PATH = $DIR & "\" & $PATH
	Else
		Local $I , $N , $POS
		$PATH = StringReplace ( $PATH , "..\" , "" )
		$N = @extended
		For $I = 1 To $N
			$POS = StringInStr ( $DIR , "\" , 0 , - 1 )
			If $POS = 0 Then ExitLoop
			$DIR = StringLeft ( $DIR , $POS - 1 )
		Next
		$PATH = $DIR & "\" & $PATH
	EndIf
	If StringRight ( $PATH , 1 ) = "\" Then $PATH = StringTrimRight ( $PATH , 1 )
	Return $PATH
EndFunc
Func CHROMEISUPDATING ( $DIR )
	Local $UPDATEINI = $DIR & "\~update\Update.ini"
	If Not FileExists ( $UPDATEINI ) Then Return
	Local $PID = IniRead ( $UPDATEINI , "general" , "pid" , "" )
	Local $EXE = IniRead ( $UPDATEINI , "general" , "exe" , "" )
	If $PID <> $ITHREADPID And ProcessExists ( $PID ) And ProcessExists ( $EXE ) Then
		Return 1
	EndIf
EndFunc
#include "include\helpers.au3"
