; Tense Breaker Windows installer (NSIS). Build: makensis installer/setup.nsi
Unicode true
!include "MUI2.nsh"

Name "Tense Breaker"
OutFile "../release/TenseBreaker-Setup.exe"
InstallDir "$LOCALAPPDATA\Programs\Tense Breaker"
InstallDirRegKey HKCU "Software\TenseBreaker" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "Tense Breaker - A Grammar Adventure Through Time"

VIProductVersion "1.0.0.0"
VIAddVersionKey "ProductName" "Tense Breaker"
VIAddVersionKey "FileDescription" "Tense Breaker Setup"
VIAddVersionKey "FileVersion" "1.0.0"
VIAddVersionKey "ProductVersion" "1.0.0"
VIAddVersionKey "CompanyName" "Tense Breaker Team"
VIAddVersionKey "LegalCopyright" "Tense Breaker Team"

!define MUI_ICON "../icon.ico"
!define MUI_UNICON "../icon.ico"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "Welcome to Tense Breaker!"
!define MUI_WELCOMEPAGE_TEXT "This will install Tense Breaker - a pixel-art platformer adventure that teaches Present Simple, Present Progressive, Past Simple and Future Simple.$\r$\n$\r$\nNo administrator rights are needed.$\r$\n$\r$\nClick Next to continue."
!define MUI_FINISHPAGE_RUN "$INSTDIR\TenseBreaker.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Play Tense Breaker now"
!define MUI_FINISHPAGE_SHOWREADME "$INSTDIR\How to Play.txt"
!define MUI_FINISHPAGE_SHOWREADME_TEXT "Show How to Play"
!define MUI_FINISHPAGE_SHOWREADME_NOTCHECKED

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Section "Install"
  SetOutPath "$INSTDIR"
  File "../build/windows/TenseBreaker.exe"
  File "../build/windows/How to Play.txt"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateDirectory "$SMPROGRAMS\Tense Breaker"
  CreateShortcut "$SMPROGRAMS\Tense Breaker\Tense Breaker.lnk" "$INSTDIR\TenseBreaker.exe"
  CreateShortcut "$SMPROGRAMS\Tense Breaker\Uninstall Tense Breaker.lnk" "$INSTDIR\Uninstall.exe"
  CreateShortcut "$DESKTOP\Tense Breaker.lnk" "$INSTDIR\TenseBreaker.exe"
  WriteRegStr HKCU "Software\TenseBreaker" "InstallDir" "$INSTDIR"
  !define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\TenseBreaker"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayName" "Tense Breaker"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayVersion" "1.0.0"
  WriteRegStr HKCU "${UNINST_KEY}" "Publisher" "Tense Breaker Team"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\TenseBreaker.exe"
  WriteRegStr HKCU "${UNINST_KEY}" "UninstallString" "$\"$INSTDIR\Uninstall.exe$\""
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  Delete "$INSTDIR\TenseBreaker.exe"
  Delete "$INSTDIR\How to Play.txt"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$DESKTOP\Tense Breaker.lnk"
  RMDir /r "$SMPROGRAMS\Tense Breaker"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\TenseBreaker"
  DeleteRegKey HKCU "Software\TenseBreaker"
SectionEnd
