; Offers to replace an existing official Modrinth App when installing by hand.
; Never runs during automatic updates. Instances, worlds and logins are kept:
; the official uninstaller only deletes data if its checkbox is ticked, and a
; silent uninstall never shows that checkbox.
!define NOADS_DIR "${__FILEDIR__}"
!define NOADS_OFFICIAL "Modrinth App"
!define NOADS_OFFICIAL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${NOADS_OFFICIAL}"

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

      MessageBox MB_YESNO|MB_ICONQUESTION|MB_DEFBUTTON2 "Show the Modrinth logo in the title bar?$\n$\nIt's copied from the app you already have and stays on this PC. ${PRODUCTNAME} is an unofficial build and isn't made or endorsed by Modrinth." IDNO noads_uninstall
        InitPluginsDir
        File "/oname=$PLUGINSDIR\copy-logo.ps1" "${NOADS_DIR}\copy-logo.ps1"
        nsExec::ExecToLog 'powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PLUGINSDIR\copy-logo.ps1" "$R5\${NOADS_OFFICIAL}.exe" "$APPDATA\${BUNDLEID}\branding"'
        Pop $R6
      noads_uninstall:

      DetailPrint "Uninstalling the official Modrinth App (keeping your data)"
      ExecWait '"$R5\uninstall.exe" /S _?=$R5' $R6
      ${If} ${FileExists} "$R5\${NOADS_OFFICIAL}.exe"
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
