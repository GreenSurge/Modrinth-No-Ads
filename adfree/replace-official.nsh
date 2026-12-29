; Offers to replace an existing official Modrinth App when installing by hand.
; Never runs during automatic updates. Instances, worlds and logins are kept:
; the official uninstaller only deletes data if its checkbox is ticked, and a
; silent uninstall never shows that checkbox.
!define NOADS_DIR "${__FILEDIR__}"
!define NOADS_OFFICIAL "Modrinth App"
!define NOADS_OFFICIAL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${NOADS_OFFICIAL}"

Var NoAdsLook

!macro NOADS_REPLACE_OFFICIAL
  ${IfNot} ${Silent}
  ${AndIf} $PassiveMode <> 1
  ${AndIf} $UpdateMode <> 1
    ReadRegStr $R5 HKCU "${NOADS_OFFICIAL_KEY}" "InstallLocation"
    ; The path is stored in quotes
    StrCpy $R6 $R5 1
    ${If} $R6 == '"'
      StrCpy $R5 $R5 -1 1
    ${EndIf}

    ${If} $R5 != ""
    ${AndIf} ${FileExists} "$R5\${NOADS_OFFICIAL}.exe"
    ${AndIf} ${FileExists} "$R5\uninstall.exe"
      MessageBox MB_YESNO|MB_ICONQUESTION "The official Modrinth App is installed.$\n$\nReplace it with ${PRODUCTNAME}? The official app will be closed and uninstalled, and ${PRODUCTNAME} will be installed in the same folder ($R5). Your instances, worlds and logins are kept." IDYES noads_replace IDNO noads_done
      noads_replace:

      MessageBox MB_YESNO|MB_ICONQUESTION|MB_DEFBUTTON2 "Keep the Modrinth name and logo?$\n$\nYour shortcut will be called Modrinth App, and it and the title bar will use the logo copied from the app you already have. It stays on this PC.$\n$\nThis is still ${PRODUCTNAME}, an unofficial build that isn't made or endorsed by Modrinth." IDNO noads_uninstall
        InitPluginsDir
        File "/oname=$PLUGINSDIR\copy-logo.ps1" "${NOADS_DIR}\copy-logo.ps1"
        nsExec::ExecToLog 'powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PLUGINSDIR\copy-logo.ps1" "$R5\${NOADS_OFFICIAL}.exe" "$APPDATA\${BUNDLEID}\branding"'
        Pop $R6
        ${If} $R6 == 0
          StrCpy $NoAdsLook 1
        ${EndIf}
      noads_uninstall:

      DetailPrint "Uninstalling the official Modrinth App (keeping your data)"
      ExecWait '"$R5\uninstall.exe" /S _?=$R5' $R6
      ${If} ${FileExists} "$R5\${NOADS_OFFICIAL}.exe"
        ; Both are installed, so keep their shortcuts apart
        StrCpy $NoAdsLook 0
        MessageBox MB_OK|MB_ICONEXCLAMATION "The official Modrinth App couldn't be removed, so you'll have both. You can uninstall it later in Windows Settings. Leave the 'delete app data' box unticked."
      ${Else}
        Delete "$R5\uninstall.exe"
        RMDir "$R5"
        ; Install where the official app was
        StrCpy $INSTDIR $R5
      ${EndIf}
      SetOutPath $INSTDIR
      noads_done:
    ${EndIf}
  ${EndIf}
!macroend

!macro NOADS_NAME_SHORTCUT folder
  InitPluginsDir
  File "/oname=$PLUGINSDIR\name-shortcut.ps1" "${NOADS_DIR}\name-shortcut.ps1"
  nsExec::Exec 'powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PLUGINSDIR\name-shortcut.ps1" "${folder}" "$INSTDIR\No-Ads Launcher.exe" "$APPDATA\ModrinthApp\branding\shortcut.ico"'
  Pop $R6
!macroend

; The Start menu shortcut exists by now. A reinstall makes a fresh one, so keep
; the chosen name if it was used before.
!macro NOADS_POSTINSTALL
  ${If} $NoAdsLook <> 1
  ${AndIf} ${FileExists} "$APPDATA\ModrinthApp\branding\shortcut.ico"
  ${AndIf} ${FileExists} "$SMPROGRAMS\Modrinth App.lnk"
    StrCpy $NoAdsLook 1
  ${EndIf}
  ${If} $NoAdsLook = 1
    !insertmacro NOADS_NAME_SHORTCUT "$SMPROGRAMS"
    !insertmacro NOADS_NAME_SHORTCUT "$DESKTOP"
  ${EndIf}
!macroend

; The desktop shortcut is made on the last page, so do that one on close.
Function .onGUIEnd
  ${If} $NoAdsLook = 1
    !insertmacro NOADS_NAME_SHORTCUT "$DESKTOP"
  ${EndIf}
FunctionEnd

; The uninstaller only knows the original name.
!macro NOADS_REMOVE_SHORTCUT file
  !insertmacro IsShortcutTarget "${file}" "$INSTDIR\${MAINBINARYNAME}.exe"
  Pop $0
  ${If} $0 = 1
    Delete "${file}"
  ${EndIf}
!macroend

!macro NOADS_PREUNINSTALL
  ${If} $UpdateMode <> 1
    !insertmacro NOADS_REMOVE_SHORTCUT "$SMPROGRAMS\Modrinth App.lnk"
    !insertmacro NOADS_REMOVE_SHORTCUT "$DESKTOP\Modrinth App.lnk"
  ${EndIf}
!macroend
