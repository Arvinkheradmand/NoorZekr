; Windows installer for NoorZekr (per-user, no admin needed).
;   makensis /DSRC=<release folder> /DVERSION=3.0.0 /DOUT=<installer path> scripts\installer.nsi
!include "MUI2.nsh"

Name "NoorZekr"
OutFile "${OUT}"
InstallDir "$LOCALAPPDATA\Programs\IQRA"
InstallDirRegKey HKCU "Software\IQRA" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "NoorZekr ${VERSION}"

!define MUI_ICON "..\iqra_app\windows\runner\resources\app_icon.ico"
!define MUI_UNICON "..\iqra_app\windows\runner\resources\app_icon.ico"
!define MUI_FINISHPAGE_RUN "$INSTDIR\iqra.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Open NoorZekr"

!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Section "NoorZekr"
  SetOutPath "$INSTDIR"
  File /r "${SRC}\*.*"
  Delete "$INSTDIR\Uninstall IQRA.exe"
  Delete "$SMPROGRAMS\IQRA.lnk"
  Delete "$DESKTOP\IQRA.lnk"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\IQRA"
  WriteUninstaller "$INSTDIR\Uninstall NoorZekr.exe"
  CreateShortcut "$SMPROGRAMS\NoorZekr.lnk" "$INSTDIR\iqra.exe"
  CreateShortcut "$DESKTOP\NoorZekr.lnk" "$INSTDIR\iqra.exe"
  WriteRegStr HKCU "Software\IQRA" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\NoorZekr" "DisplayName" "NoorZekr"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\NoorZekr" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\NoorZekr" "Publisher" "NoorZekr contributors"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\NoorZekr" "DisplayIcon" "$INSTDIR\iqra.exe"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\NoorZekr" "UninstallString" "$INSTDIR\Uninstall NoorZekr.exe"
SectionEnd

Section "Uninstall"
  Delete "$SMPROGRAMS\NoorZekr.lnk"
  Delete "$SMPROGRAMS\IQRA.lnk"
  Delete "$DESKTOP\NoorZekr.lnk"
  Delete "$DESKTOP\IQRA.lnk"
  RMDir /r "$INSTDIR"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\NoorZekr"
  DeleteRegKey HKCU "Software\IQRA"
SectionEnd
