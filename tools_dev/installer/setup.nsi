Unicode true
!include "MUI2.nsh"
!define APP "Waifu Strikers"
; the game used to be called this: its folder, registry keys and save folder keep the old name so updates land in the same place
!define OLD "Waifu Bowling"
!define VER "19"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\WaifuBowling"
Name "${APP}"
OutFile "/home/claude/builds/zips/WaifuStrikers-Setup.exe"
; per-user install: no admin prompt, and the game can write its packs and models folders
RequestExecutionLevel user
InstallDir "$LOCALAPPDATA\Programs\WaifuBowling"
InstallDirRegKey HKCU "Software\WaifuBowling" "InstallDir"
SetCompressor zlib
!define MUI_ICON "/home/claude/tools_win/icon.ico"
!define MUI_UNICON "/home/claude/tools_win/icon.ico"
!define MUI_ABORTWARNING
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\WaifuStrikers.exe"
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Section "Waifu Strikers (required)" Main
  SectionIn RO
  SetOutPath "$INSTDIR"
  ClearErrors
  File "/home/claude/builds/v19/WaifuStrikers.exe"
  Delete "$INSTDIR\WaifuBowling.exe"
  Delete "$DESKTOP\${OLD}.lnk"
  Delete "$SMPROGRAMS\${OLD}\${OLD}.lnk"
  Delete "$SMPROGRAMS\${OLD}\Make Character Pack.lnk"
  Delete "$SMPROGRAMS\${OLD}\Uninstall.lnk"
  RMDir "$SMPROGRAMS\${OLD}"
  File "/home/claude/tools_win/Make Character Pack.bat"
  File "/home/claude/tools_win/icon.ico"
  CreateDirectory "$INSTDIR\packs"
  CreateDirectory "$INSTDIR\models"
  CreateDirectory "$SMPROGRAMS\${APP}"
  CreateShortcut "$SMPROGRAMS\${APP}\${APP}.lnk" "$INSTDIR\WaifuStrikers.exe" "" "$INSTDIR\icon.ico"
  CreateShortcut "$SMPROGRAMS\${APP}\Make Character Pack.lnk" "$INSTDIR\Make Character Pack.bat"
  CreateShortcut "$SMPROGRAMS\${APP}\Uninstall.lnk" "$INSTDIR\Uninstall.exe"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "Software\WaifuBowling" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${KEY}" "DisplayName" "${APP}"
  WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VER}"
  WriteRegStr HKCU "${KEY}" "DisplayIcon" "$INSTDIR\icon.ico"
  WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "${KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${KEY}" "NoRepair" 1
SectionEnd

Section "Desktop shortcut" Desk
  CreateShortcut "$DESKTOP\${APP}.lnk" "$INSTDIR\WaifuStrikers.exe" "" "$INSTDIR\icon.ico"
SectionEnd

Section "Uninstall"
  Delete "$INSTDIR\WaifuStrikers.exe"
  Delete "$INSTDIR\Make Character Pack.bat"
  Delete "$INSTDIR\icon.ico"
  Delete "$INSTDIR\Uninstall.exe"
  Delete "$DESKTOP\${APP}.lnk"
  RMDir /r "$SMPROGRAMS\${APP}"
  ; only remove the added characters if the player says so, and only these two folders
  MessageBox MB_YESNO|MB_ICONQUESTION|MB_DEFBUTTON2 "Also delete your character packs and models?" /SD IDNO IDNO keep
    RMDir /r "$INSTDIR\packs"
    RMDir /r "$INSTDIR\models"
  keep:
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "${KEY}"
  DeleteRegKey HKCU "Software\WaifuBowling"
SectionEnd
