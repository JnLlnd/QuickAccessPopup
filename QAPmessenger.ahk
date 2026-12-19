;===============================================
/*

Quick Access Popup Messenger
Written using AutoHotkey_L v1.1.09.03+ (http://ahkscript.org/)
By Jean Lalonde (JnLlnd on AHKScript.org forum)
	
DESCRIPTION

Called from Explorer context menus to send messages to QAP in order to launch various actions like:
- add the selected folder to favorites (message "AddFolder")
- add the selected file to favorites (message "AddFile")
- add the selected folder to favorites in express mode (message "AddFolderXpress")
- add the selected file tofavorites in express mode (message "AddFileXpress")
See RECEIVE_QAPMESSENGER function in QuickAccessPopup.ahk for details.

HISTORY
=======

Version: 1.5 (2026-12-19)
- when QAP is running with administrator privileges, show a specific message (instead of "not running") with an option to open the help page
- add Russian (RU), Simplified Chinese (ZH-CN) and Japanese (JA) languages

Version: 1.4 (2019-10-17)
- get the user's language from settings file in working directory following changes in v10
  - for Easy Setup: get the value from Windows registry key WorkingFolder
  - for portable installation: get it from ini file in script directory
- alternative settings file option is not supported (at worst, QAPmessenger will default to EN)

Version: 1.3 (2018-09-30)
- save script as UTF-8 (with BOM) to support foreign language charsets
- insert language variables in main script

Version: 1.2 (2018-09-15)
- add localization using QAP language files

Version: 1.1.9 BETA (2018-09-14)
- add localization using QAP language files

Version: 1.1.1 BETA (2017-07-11)
- add action to import ,lnk files (Windows shortcuts)

Version: 1.1 (2016-09-01)
- addig diagnostic code activated by value DiagMode in section Global of QAP ini file
- find the working directory to read the QAP ini file and write its diag file to this directory

Version: 1.0 (2016-06-20)
- small adjustment to prevent the cursor to shortly turn to wait image when showing menu from Desktop background

Version: 0.4 beta (2016-06-06)
- check if QAP is running before sending message; if not display error message
- improved message if QAPmessenger is launched directly

Version: 0.3 beta (2016-05-24)
- improve version number and branch mangement

Version: 0.2 beta (2016-04-29)
- check for result 0xFFFF flagging an open settings window in QAP

Version: 0.1 beta (2016-04-25)
- initial alpha test release
- implement message "AddFolder", "AddFile", "AddFolderXpress" and "AddFileXpress"
- manage result codes sent by QAP: 1 for success, FAIL or 0 if an error occurred

*/ 
;========================================================================================================================
; --- COMPILER DIRECTIVES ---
;========================================================================================================================

; Doc: http://fincs.ahk4.net/Ahk2ExeDirectives.htm
; Note: prefix comma with `

;@Ahk2Exe-SetName QAP Messenger
;@Ahk2Exe-SetDescription Send messages to Quick Access Popup
;@Ahk2Exe-SetVersion 1.5
;@Ahk2Exe-SetOrigFilename QAPmessenger.exe


;========================================================================================================================
; INITIALIZATION
;========================================================================================================================

#NoEnv
#SingleInstance force
#KeyHistory 0
ListLines, Off

g_strAppNameText := "Quick Access Popup Messenger"
g_strAppNameFile := "QAPmessenger"
g_strAppVersion := "1.5"
g_strAppVersionBranch := "prod"
g_strAppVersionLong := "v" . g_strAppVersion . (g_strAppVersionBranch <> "prod" ? " " . g_strAppVersionBranch : "")
g_stTargetAppTitle := "Quick Access Popup ahk_class JeanLalonde.ca"
g_stTargetAppTitleDev := "Quick Access Popup ahk_class AutoHotkeyGUI"
g_stTargetAppName := "Quick Access Popup"
g_strUrlAdminHelp := "https://www.quickaccesspopup.com/can-qap-launch-an-application-with-administrator-privileges/"
g_strQAPNameFile := "QuickAccessPopup"

gosub, SetQAPWorkingDirectory

; Force A_WorkingDir to A_ScriptDir if uncomplied (development environment)
;@Ahk2Exe-IgnoreBegin
; Start of code for development environment only - won't be compiled
; see http://fincs.ahk4.net/Ahk2ExeDirectives.htm
SetWorkingDir, %A_ScriptDir%
; to test user data directory: SetWorkingDir, %A_AppData%\Quick Access Popup
; / End of code for developement enviuronment only - won't be compiled
;@Ahk2Exe-IgnoreEnd

g_blnDiagMode := False
g_strDiagFile := A_WorkingDir . "\" . g_strAppNameFile . "-DIAG.txt"
g_strIniFile := A_WorkingDir . "\" . g_strQAPNameFile . ".ini"

; Set developement ini file

;@Ahk2Exe-IgnoreBegin
; Start of code for developement environment only - won't be compiled
if (A_ComputerName = "JEAN-PC") ; for my home PC
	g_strIniFile := A_WorkingDir . "\" . g_strQAPNameFile . "-HOME.ini"
else if InStr(A_ComputerName, "STIC") ; for my work hotkeys
	g_strIniFile := A_WorkingDir . "\" . g_strQAPNameFile . "-WORK.ini"
; / End of code for developement environment only - won't be compiled
;@Ahk2Exe-IgnoreEnd


IniRead, g_blnDiagMode, %g_strIniFile%, Global, DiagMode, 0
IniRead, g_strLanguageCode, %g_strIniFile%, Global, LanguageCode, EN

gosub, InitLanguageVariables

if QAPisRunning()
{
	; Use traditional method, not expression
	g_strParam0 = %0% ; number of parameters
	g_strParam1 = %1% ; fisrt parameter, the command name
	g_strParam2 = %2% ; second parameter, the selected path or filename
	
	Diag("g_strParam0", g_strParam0)

	if (g_strParam0 > 0) and StrLen(g_strParam1)
	{
		Diag("Send_WM_COPYDATA:Param", g_strParam1 . "|" . g_strParam2)
		Diag("Send_WM_COPYDATA:g_stTargetAppTitle", g_stTargetAppTitle)
		; try to send message to compiled QAP
		intResult := Send_WM_COPYDATA(g_strParam1 . "|" . g_strParam2, g_stTargetAppTitle)
		; returns FAIL or 0 if an error occurred, 0xFFFF if a QAP window is open or 1 if success
		Diag("Send_WM_COPYDATA (1=OK)", intResult)
		
		; if error, check if running in dev
		if (intResult <> 1) and (intResult <> 0xFFFF)
		{
			intResult := Send_WM_COPYDATA(g_strParam1 . "|" . g_strParam2, g_stTargetAppTitleDev)
			Diag("Send_WM_COPYDATA-DEV:intResult", intResult)
		}
		
		if (intResult = 0xFFFF)
			Oops(lMessengerCloseQAPSettings . "`n`n" . lMessengerHelp, g_stTargetAppName)
	}
	else
		Oops(lMessengerDoNotRun . "`n`n" . lMessengerHelp, g_strAppNameText, g_stTargetAppName)
}
else if QAPisElevated()
{
	MsgBox, 52, % L("~1~ (~2~)", g_strAppNameText, g_strAppVersionLong), % L(lMessengerErrorElevated . "`n`n" . lMessengerOpenHelpPage, g_stTargetAppName) ; 52 = Yes/No + Exclamation
	IfMsgBox, Yes
		Run, %g_strUrlAdminHelp%
}
else
	Oops(lMessengerErrorNotRunning . "`n`n" . lMessengerHelp, g_stTargetAppName)

return


;-----------------------------------------------------------
InitLanguageVariables:
;-----------------------------------------------------------

; Default English strings, replaced below by translations if available for the current language
lMessengerCloseQAPSettings := "A settings window is open in ~1~, possibly with unsaved changes.`n`nPlease, close the settings windows before using this context menu."
lMessengerDoNotRun := "Do not run ~1~ directly. You can:`n`n- right-click a file or a folder icon in Explorer to add them to the menu`n- right-click Explorer window background to add the current folder`n- right-click the Desktop background to popup the menu.`n`nMake sure ~2~ is launched before using its context menus. See ""Context menus"" checkbox in ~2~ ""Options"" window."
lMessengerErrorNotRunning := "An error occurred.`n`nMake sure ~1~ is running before using its context menus."
lMessengerHelp := "Search for ""Messenger"" on www.QuickAccessPopup.com for help."
lMessengerErrorElevated := "~1~ is running with administrator privileges. Windows blocks the messages sent by the context menus to an application running as administrator.`n`nTo use the context menus, run ~1~ without administrator privileges."
lMessengerOpenHelpPage := "Do you want to open the help page on www.QuickAccessPopup.com?"

if (g_strLanguageCode = "DE")
{
	lMessengerCloseQAPSettings := "Ein Einstellungsfenster ist offen in ~1~, möglicherweise mit ungespeicherten Änderungen.`n`nSchliessen Sie bitte das Einstellungsfenster, bevor Sie dieses Kontextmenü verwenden."
	lMessengerDoNotRun := "Starten Sie ~1~ nicht direkt. Sie können:`n`n- eine Datei oder einen Ordner per Rechtsklick im Explorer zum Menü hinzufügen`n- im Explorerfenster-Hintergrund rechtsklicken um den aktuellen Ordner hinzuzufügen`n- auf dem Desktop-Hintergrund rechtsklicken um das Menü anzuzeigen.`n`nStellen Sie sicher, daß ~2~ gestartet ist, bevor Sie dessen Kontextmenüs verwenden. Siehe ""Kontextmenüs"" Kontrollkästchen im ~2~ ""Optionen"" Fenster."
	lMessengerErrorNotRunning := "Ein Fehler ist aufgetreten.`n`nStellen Sie sicher, daß ~1~ läuft, bevor Sie dessen Kontextmenüs verwenden."
	lMessengerHelp := "Suche nach ""Messenger"" auf www.QuickAccessPopup.com für Unterstützung."
	lMessengerErrorElevated := "~1~ läuft mit Administrator-Rechten. Windows blockiert Nachrichten, die von Kontextmenüs an Anwendungen gesendet werden, die mit erhöhten Privilegien laufen.`n`nUm die Kontextmenüs zu verwenden, starten Sie ~1~ ohne Admin-Rechte."
	lMessengerOpenHelpPage := "Wollen Sie die Hilfeseite auf www.QuickAccessPopup.com öffnen?"
}
else if (g_strLanguageCode = "ES")
{
	lMessengerCloseQAPSettings := "Hay una ventana de configuración abierta en ~1~, posiblemente con cambios sin guardar.`n`nCierre las ventanas de configuración antes de usar este menú contextual."
	lMessengerDoNotRun := "No ejecute ~1~ directamente. Puede:`n`n- hacer clic con el botón derecho en el icono de un archivo o de una carpeta en el Explorador para añadirlo al menú`n- hacer clic con el botón derecho en el fondo de una ventana del Explorador para añadir la carpeta actual`n- hacer clic con el botón derecho en el fondo del escritorio para abrir el menú emergente.`n`nAsegúrese de que ~2~ esté en ejecución antes de usar sus menús contextuales. Vea la casilla ""Menús contextuales"" en la ventana ""Opciones"" de ~2~."
	lMessengerErrorNotRunning := "Se ha producido un error.`n`nAsegúrese de que ~1~ esté en ejecución antes de usar sus menús contextuales."
	lMessengerHelp := "Busque ""Messenger"" en www.QuickAccessPopup.com para obtener ayuda."
	lMessengerErrorElevated := "~1~ se está ejecutando con privilegios de administrador. Windows bloquea los mensajes enviados por los menús contextuales a una aplicación que se ejecuta como administrador.`n`nPara usar los menús contextuales, ejecute ~1~ sin privilegios de administrador."
	lMessengerOpenHelpPage := "¿Desea abrir la página de ayuda en www.QuickAccessPopup.com?"
}
else if (g_strLanguageCode = "FR")
{
	lMessengerCloseQAPSettings := "Une fenêtre de paramètres est ouverte dans ~1~, peut-être avec des changements non enregistrés.`n`nVeuillez fermer les fenêtres de paramètres avant d'utiliser ce menu contextuel."
	lMessengerDoNotRun := "N'exécutez pas ~1~ directement. Vous pouvez:`n`n- faire un clic-droite sur l'icône d'un fichier ou d'un dossier dans l'Explorateur pour l'ajouter au menu`n- clic-droite dans le fond d'une fenêtre de l'Explorateur pour ajouter le dossier affiché`n- clic-droite sur le fond du Bureau pour afficher le menu.`n`nAssurez-vous que ~2~ est lancé avant d'utiliser ses menus contextuels. Voir la case à cocher ""Menus contextuels"" dans la fenêtre ""Options"" de ~2~."
	lMessengerErrorNotRunning := "Une erreur s'est produite.`n`nAssurez-vous que ~1~ est lancé avant d'utiliser ses menus contextuels."
	lMessengerHelp := "Recherchez ""Messenger"" sur www.QuickAccessPopup.com pour de l'aide."
	lMessengerErrorElevated := "~1~ est lancé avec les privilèges d'administrateur. Windows bloque les messages envoyés par les menus contextuels à une application lancée en tant qu'administrateur.`n`nPour utiliser les menus contextuels, lancez ~1~ sans les privilèges d'administrateur."
	lMessengerOpenHelpPage := "Voulez-vous ouvrir la page d'aide sur www.QuickAccessPopup.com?"
}
else if (g_strLanguageCode = "IT")
{
	lMessengerCloseQAPSettings := "Una finestra delle Impostazioni è aperta in ~1~, eventualmente con modifiche non salvate.`n`nSi consiglia di chiudere le finestre di impostazioni prima di usare questo menù contestuale."
	lMessengerDoNotRun := "Non eseguire ~1~ direttamente. Puoi in alternativa:`n`n- fare un click-destro su un'icona di file/cartella in Explorer per aggiungerli al menù`n- click-destro in una finestra di Explorer (ossia sul suo sfondo) per aggiungere tale cartella`n- click-destro sullo sfondo del Desktop per aprire il menù a popup.`n`nAssicurati che ~2~ sia in esecuzione prima di usare i suoi menù contestuali. Vedere la casella di spunta ""Menù contestuali"" nella finestra ""Opzioni"" ~2~."
	lMessengerErrorNotRunning := "Si è verificato un errore.`n`nAssicurati che ~1~ sia in esecuzione prima di usare i suoi menù contestuali."
	lMessengerHelp := "Cerca ""Messenger"" su www.QuickAccessPopup.com per aiuto."
}
else if (g_strLanguageCode = "KO")
{
	lMessengerCloseQAPSettings := "설정 창이 ~1~에서 열리고 저장되지 않은 변경 사항이 있을 수 있습니다..`n`n이 상황에 맞는 메뉴를 사용하기 전에 설정 창을 닫으세요."
	lMessengerDoNotRun := "~1~을 직접 실행하지 마세요. 실행 방식:`n`n- 탐색기에서 파일이나 폴더 아이콘을 마우스 오른쪽 단추로 클릭하여 메뉴에 추가.`n- 현재 폴더를 추가하려면 탐색기 창 배경을 마우스 오른쪽 단추로 클릭.`n- 바탕 화면 배경을 마우스 오른쪽 버튼으로 클릭하여 메뉴 팝업.`n`n컨텍스트 메뉴를 사용하기 전에 ~2~가 시작되었는지 확인하세요. ~2~ ""옵션""창에서 ""컨텍스트 메뉴""확인란을 참조하세요."
	lMessengerErrorNotRunning := "에러 발생.`n`n컨텍스트 메뉴를 사용하기 전에 ~1~이 실행 중인지 확인하세요."
	lMessengerHelp := "도움을 받으려면 www.QuickAccessPopup.com에서 ""Messenger""를 검색하세요."
	lMessengerErrorElevated := "~1~이(가) 관리자 권한으로 실행 중입니다. Windows는 관리자 권한으로 실행되는 애플리케이션에 대해 컨텍스트 메뉴를 통해 전달되는 메시지를 차단합니다.`n`n컨텍스트 메뉴를 사용하려면 관리자 권한 없이 ~1~을(를) 실행하십시오."
	lMessengerOpenHelpPage := "www.QuickAccessPopup.com에서 도움말 페이지를 여시겠습니까?"
}
else if (g_strLanguageCode = "NL")
{
	lMessengerCloseQAPSettings := "Het Voorkeurenmenu is open in ~1~, mogelijk met onopgeslagen wijzigingen.`n`nSluit alsjeblieft het venster alvorens het contextmenu te gebruiken."
	lMessengerDoNotRun := "Start ~1~ niet direct. Je kunt gebruik maken van:`n`n- Klik met de rechtermuisknop op een bestand of map in Explorer om deze toe te voegen aan het menu`n- Klik met de rechtermuisknop op de achtergrond van Explorer om de geopende map toe te voegen`n- Klik met de rechtermuisknop op het bureaublad om QAP te openen.`n`nZorg ervoor dat ~2~ geopend is voordat de contextmenu's gebruikt kunnen worden. Zie de ""Context menu's""-optie in ~2~ ""Voorkeuren""."
	lMessengerErrorNotRunning := "Er is een fout opgetreden.`n`nZorg er alsjeblieft voor dat ~1~ geladen is voor het gebruik van het context menu."
	lMessengerHelp := "Zoek naar ""Messenger"" op www.QuickAccessPopup.com voor hulp."
	lMessengerErrorElevated := "~1~ wordt uitgevoerd met administratorrechten. Windows blokkeert berichten die vanuit contextmenu's worden verstuurd naar een toepassing die als administrator wordt uitgevoerd.`n`nOm de contextmenu's te kunnen gebruiken, moet je ~1~ uitvoeren zonder administratorrechten."
	lMessengerOpenHelpPage := "Wil je de help-pagina openen op www.quickaccesspopup.com?"
}
else if (g_strLanguageCode = "PT")
{
	lMessengerCloseQAPSettings := "É aberta uma janela em ~1~, possivelmente com alterações não guardadas.`n`nPor favor, feche as janelas de definições antes, usando este menu de contexto."
	lMessengerDoNotRun := "Não execute o ~1~ directamente. Pode:`n`n- clicar com o botão direito do rato num ícone de ficheiro ou pasta no Explorador para adicioná-los ao menu`n- clicar com o botão direito do rato no fundo da janela do Explorador para adicionar a pasta actual`n- clicar com o botão direito do rato no fundo do Ambiente de Trabalho para fazer emergir o menu.`n`nCertifique-se que o ~2~ está aberto antes de usar os seus menus de contexto. Ver caixa de selecção ""Menus de Contexto"" na janela ""Opções"" do ~2~."
	lMessengerErrorNotRunning := "Ocorreu um erro.`n`nCertifique-se de que o ~1~ está em execução antes de usar os seus menus de contexto."
	lMessengerHelp := "Procure o ""Messenger"" em www.QuickAccessPopup.com para ajuda."
}
else if (g_strLanguageCode = "PT-BR")
{
	lMessengerCloseQAPSettings := "Uma janela de configurações ~1~ é aberta, possivelmente com alterações não salvas.`n`nPor favor, feche a janela de configurações antes de usar este menu de contexto."
	lMessengerDoNotRun := "Não execute o ~1~ diretamente. Você pode:`n`n- clicar com o botão direito do mouse em um arquivo ou ícone de pasta no Explorer para adicioná-los ao menu`n- clicar com o botão direito do mouse no fundo da janela do Explorer para adicionar a pasta atual`n- clicar com o botão direito no plano de fundo da área de trabalho para abrir o menu.`n`nCertifique-se de que o ~2~ foi executado antes de usar seus menus de contexto. Veja a caixa de marcação ""Menus de contexto"" na janela de ""Opções"" ~2~."
	lMessengerErrorNotRunning := "Ocorreu um erro.`n`nCerifique-se de que o ~1~ está em execução antes de usar seus menus de contexto."
	lMessengerHelp := "Pesquise por ""Messenger"" em www.QuickAccessPopup.com para ajuda."
	lMessengerErrorElevated := "O ~1~ está sendo executado com privilégios de administrador. O Windows bloqueia as mensagens enviadas pelos menus de contexto para um aplicativo executado como administrador.`n`nPara usar os menus de contexto, execute ~1~ sem privilégios de administrador."
	lMessengerOpenHelpPage := "Você deseja abrir a página de ajuda em www.QuickAccessPopup.com?"
}
else if (g_strLanguageCode = "PL")
{
	lMessengerCloseQAPSettings := "Okno ustawień jest otwarte w ~1~, prawdopodobnie z niezapisanymi zmianami.`n`nZamknij okno ustawień przed użyciem tego menu kontekstowego."
	lMessengerDoNotRun := "Nie uruchamiaj ~1~ bezpośrednio. Możesz:`n`n- dodać plik lub folder do menu, klikając prawym przyciskiem myszy w Eksploratorze`n- kliknąć prawym przyciskiem myszy w tle okna Eksploratora, aby dodać bieżący folder`n- kliknąć prawym przyciskiem myszy w tle pulpitu, aby wyświetlić menu.`n`nUpewnij się, że ~2~ jest uruchomiony przed użyciem jego menu kontekstowego. Zobacz pole wyboru ""Menu kontekstowe"" w oknie ""Opcje"" ~2~."
	lMessengerErrorNotRunning := "Wystąpił błąd.`n`nUpewnij się, że ~1~ jest uruchomiony przed użyciem jego menu kontekstowego."
	lMessengerHelp := "Wyszukaj ""Messenger"" na stronie www.QuickAccessPopup.com, aby uzyskać pomoc."
	lMessengerErrorElevated := "~1~ działa z uprawnieniami administratora. System Windows blokuje komunikaty wysyłane przez menu kontekstowe do aplikacji uruchomionej jako administrator.`n`nAby korzystać z menu kontekstowych, uruchom ~1~ bez uprawnień administratora."
	lMessengerOpenHelpPage := "Czy chcesz otworzyć stronę pomocy w witrynie www.QuickAccessPopup.com?"
}
else if (g_strLanguageCode = "RU")
{
	lMessengerCloseQAPSettings := "Окно настроек открыто в ~1~, возможно, с несохраненными изменениями.`n`nПожалуйста, закройте окна настроек перед использованием этого контекстного меню."
	lMessengerDoNotRun := "Не запускайте ~1~ напрямую. Вы можете:`n`n- щелкнуть правой кнопкой мыши файл или значок папки в Проводнике, чтобы добавить их в меню`n- щелкнуть правой кнопкой мыши фон окна Проводника, чтобы добавить текущую папку`n- щелкнуть правой кнопкой мыши фон рабочего стола, чтобы открыть меню.`n`nУбедитесь, что ~2~ запущен перед использованием его контекстного меню. Посмотрите, установлен ли флажок контекстного меню в окне ~2~."
	lMessengerErrorNotRunning := "Произошла ошибка.`n`nУбедитесь, что ~1~ работает, прежде чем использовать его контекстное меню."
	lMessengerHelp := "Поиск Messenger на www.QuickAccessPopup.com для помощи."
}
else if (g_strLanguageCode = "ZH-CN")
{
	lMessengerCloseQAPSettings := "~1~ 中有个设置窗口正处于打开状态，可能有未保存的修改内容。`n`n使用该上下文菜单的时候，请先关闭设置窗口"
	lMessengerDoNotRun := "不要直接运行 ~1~ 。你可以：`n`n- 在文件或者文件夹图标上单击右键将它们添加到菜单中。`n- 在资源管理器空白位置单击右键将当前文件夹添加到菜单。`n- 在桌面空白处单击右键弹出菜单。`n`n在使用上下文菜单时请确保 ~2~ 正在运行。在 ~2~ ""选项""中查看""上下文菜单""中勾选框。"
	lMessengerErrorNotRunning := "遇到一个错误。`n`n使用上下文菜单的时候请确保 ~1~ 处于运行状态。"
	lMessengerHelp := "在 www.QuickAccessPopup.com 上的 ""Messenger"" 进行搜索以获得帮助。"
}
else if (g_strLanguageCode = "JA")
{
	lMessengerCloseQAPSettings := "~1~ で設定ウィンドウが開かれており、保存されていない変更がある可能性があります。`n`nコンテキストメニューを使用する前に、設定ウィンドウを閉じることをお勧めします。"
	lMessengerDoNotRun := "~1~ を直接実行しないでください。代わりに以下の操作が可能です:`n`n- エクスプローラーでファイル/フォルダーを右クリックしてメニューに追加`n- エクスプローラーの背景を右クリックしてそのフォルダーを追加`n- デスクトップの背景を右クリックしてポップアップメニューを表示`n`nコンテキストメニューを使用する前に ~2~ が実行中であることを確認してください。「オプション」ウィンドウの「コンテキストメニュー」設定を確認してください。"
	lMessengerErrorNotRunning := "エラーが発生しました。`n`nコンテキストメニューを使用する前に ~1~ が実行中であることを確認してください。"
	lMessengerHelp := "ヘルプについては www.QuickAccessPopup.com で ""Messenger"" を検索してください。"
	lMessengerErrorElevated := "~1~ は管理者権限で実行されています。Windowsは、管理者として実行中のアプリケーションに対して、コンテキストメニューからのメッセージ送信をブロックします。`n`nコンテキストメニューを使用するには、~1~ を管理者権限なしで実行してください。"
	lMessengerOpenHelpPage := "www.QuickAccessPopup.com のヘルプページを開きますか?"
}

lMessengerCloseQAPSettings := StrReplace(lMessengerCloseQAPSettings, "``n", "`n")
lMessengerDoNotRun := StrReplace(lMessengerDoNotRun, "``n", "`n")
lMessengerErrorNotRunning := StrReplace(lMessengerErrorNotRunning, "``n", "`n")
lMessengerHelp := StrReplace(lMessengerHelp, "``n", "`n")
lMessengerErrorElevated := StrReplace(lMessengerErrorElevated, "``n", "`n")
lMessengerOpenHelpPage := StrReplace(lMessengerOpenHelpPage, "``n", "`n")

return
;-----------------------------------------------------------


;-----------------------------------------------------------
Send_WM_COPYDATA(ByRef strStringToSend, ByRef strTargetScriptTitle) ; ByRef saves a little memory in this case.
; Adapted from AHK documentation (https://autohotkey.com/docs/commands/OnMessage.htm)
; This function sends the specified string to the specified window and returns the reply.
; The reply is 1 if the target window processed the message, or 0 if it ignored it.
;-----------------------------------------------------------
{
    VarSetCapacity(varCopyDataStruct, 3 * A_PtrSize, 0) ; Set up the structure's memory area.
	
    ; First set the structure's cbData member to the size of the string, including its zero terminator:
    intSizeInBytes := (StrLen(strStringToSend) + 1) * (A_IsUnicode ? 2 : 1)
    NumPut(intSizeInBytes, varCopyDataStruct, A_PtrSize) ; OS requires that this be done.
    NumPut(&strStringToSend, varCopyDataStruct, 2 * A_PtrSize) ; Set lpData to point to the string itself.

	strPrevDetectHiddenWindows := A_DetectHiddenWindows
    intPrevTitleMatchMode := A_TitleMatchMode
    DetectHiddenWindows On
    SetTitleMatchMode 2
	
    SendMessage, 0x4a, 0, &varCopyDataStruct, , %strTargetScriptTitle% ; 0x4a is WM_COPYDATA. Must use Send not Post.
	
    DetectHiddenWindows %strPrevDetectHiddenWindows% ; Restore original setting for the caller.
    SetTitleMatchMode %intPrevTitleMatchMode% ; Same.
	
    return ErrorLevel ; Return SendMessage's reply back to our caller.
}
;-----------------------------------------------------------


;------------------------------------------------
Oops(strMessage, objVariables*)
;------------------------------------------------
{
	global g_strAppNameText
	global g_strAppVersionLong
	
	MsgBox, 48, % L("~1~ (~2~)", g_strAppNameText, g_strAppVersionLong), % L(strMessage, objVariables*)
}
; ------------------------------------------------


;------------------------------------------------
L(strMessage, objVariables*)
;------------------------------------------------
{
	Loop
	{
		if InStr(strMessage, "~" . A_Index . "~")
			StringReplace, strMessage, strMessage, ~%A_Index%~, % objVariables[A_Index], A
 		else
			break
	}
	
	return strMessage
}
;------------------------------------------------


;------------------------------------------------------------
QAPisRunning()
;------------------------------------------------------------
{
    strPrevDetectHiddenWindows := A_DetectHiddenWindows
    intPrevTitleMatchMode := A_TitleMatchMode
    DetectHiddenWindows, On
    SetTitleMatchMode, 2
	
	SendMessage, 0x2224, , , , Quick Access Popup ahk_class JeanLalonde.ca ; USE v7.2 OR ahk_class JeanLalonde.ca
	intErrorLevel := ErrorLevel
	Diag("QAPisRunning:ErrorLevel (1=OK)", intErrorLevel)
    DetectHiddenWindows, %strPrevDetectHiddenWindows%
    SetTitleMatchMode, %intPrevTitleMatchMode%
	Sleep, -1 ; prevent the cursor to turn to WAIT image for 5 seconds (did not search why) when showing menu from Desktop background
	
    return (intErrorLevel = 1) ; QAP reply 1 if it runs, else SendMessage returns "FAIL".
}
;------------------------------------------------------------


;------------------------------------------------------------
QAPisElevated()
; Called when QAPisRunning() failed. Returns true if the QAP window exists but our message
; was blocked by UIPI (QAP running with administrator privileges, Messenger not).
;------------------------------------------------------------
{
	global g_stTargetAppTitle

	if (A_IsAdmin) ; an elevated Messenger can send messages to QAP, UIPI is not the cause
		return false

	strPrevDetectHiddenWindows := A_DetectHiddenWindows
	intPrevTitleMatchMode := A_TitleMatchMode
	DetectHiddenWindows, On
	SetTitleMatchMode, 2
	intHwnd := WinExist(g_stTargetAppTitle)
	DetectHiddenWindows, %strPrevDetectHiddenWindows%
	SetTitleMatchMode, %intPrevTitleMatchMode%
	Diag("QAPisElevated:intHwnd", intHwnd)

	if !(intHwnd) ; QAP window not found, QAP is really not running
		return false

	; SendMessage does not set A_LastError, use DllCall; 0x2 = SMTO_ABORTIFHUNG, timeout 2000 ms
	intResult := DllCall("SendMessageTimeout", "Ptr", intHwnd, "UInt", 0x2224, "Ptr", 0, "Ptr", 0
		, "UInt", 0x2, "UInt", 2000, "Ptr*", intReply, "Ptr")
	intLastError := A_LastError
	Diag("QAPisElevated:intResult|A_LastError", intResult . "|" . intLastError)

	return (!intResult and intLastError = 5) ; 5 = ERROR_ACCESS_DENIED (message blocked by UIPI)
}
;------------------------------------------------------------


;-----------------------------------------------------------
SetQAPWorkingDirectory:
;-----------------------------------------------------------

; See the same command in QuickAccessPopup.ahk for explanations
if !FileExist(A_ScriptDir . "\_do_not_remove_or_rename.txt")
{
	g_blnPortableMode := true ; set this variable for use later during init
	SetWorkingDir, %A_ScriptDir% ; do not support alternative settings files, always use value in scriptdir (at worst, default to EN)
	return
}

g_blnPortableMode := false ; set this variable for use later during init

strWorkingFolder := GetRegistry("HKEY_CURRENT_USER\Software\Jean Lalonde\Quick Access Popup", "WorkingFolder")
if !StrLen(strWorkingFolder)
	strWorkingFolder := A_AppData . "\Quick Access Popup"

SetWorkingDir, %strWorkingFolder%

return
;-----------------------------------------------------------


;------------------------------------------------
Diag(strName, strData)
;------------------------------------------------
{
	global g_blnDiagMode
	global g_strDiagFile

	if !(g_blnDiagMode)
		return

	FormatTime, strNow, %A_Now%, yyyyMMdd@HH:mm:ss
	loop
	{
		FileAppend, %strNow%.%A_MSec%`t%strName%`t%strData%`n, %g_strDiagFile%
		if ErrorLevel
			Sleep, 20
	}
	until !ErrorLevel or (A_Index > 50) ; after 1 second (20ms x 50), we have a problem
}
;------------------------------------------------


;---------------------------------------------------------
GetRegistry(strKeyName, strValueName)
;---------------------------------------------------------
{
	RegRead, strValue, %strKeyName%, %strValueName%
	
	return strValue
}
;---------------------------------------------------------


