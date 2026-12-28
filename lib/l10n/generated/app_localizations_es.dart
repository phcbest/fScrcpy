// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get coreOpenFolder => 'Abrir carpeta';

  @override
  String coreTimeMachineSavedCrashFor(Object pkg, Object activityCount) {
    return 'La Máquina del tiempo guardó el fallo de $pkg ($activityCount eventos de Activity)';
  }

  @override
  String coreCrashTimeMachineActiveOn(Object watchedDevices) {
    return 'Máquina del tiempo de fallos activa en $watchedDevices dispositivo(s) (clic para configurar)';
  }

  @override
  String coreTimeMachineActiveDeviceS(
    Object watchedDevices,
    Object latestPackage,
  ) {
    return 'Máquina del tiempo activa ($watchedDevices dispositivo(s)) · Último fallo: $latestPackage (clic para abrir carpeta)';
  }

  @override
  String get coreTimeMachine => 'Máquina del tiempo';

  @override
  String coreTimeMachine2(Object capturedCount) {
    return 'Máquina del tiempo ($capturedCount)';
  }

  @override
  String get coreFiltersOutUnrelatedBackgroundSystem =>
      'Filtra los fallos de servicios del sistema o del fabricante en segundo plano para registrar solo los fallos de la aplicación que estás usando.';

  @override
  String get coreActiveForegroundApplicationOnly =>
      'Solo aplicación activa en primer plano';

  @override
  String get coreEnableAutomaticCrashRecording =>
      'Habilitar registro automático de fallos';

  @override
  String get coreContinuouslyRecordsActivityLifecycleTrails =>
      'Registra continuamente el ciclo de vida de Activity mediante ADB Server TCP. Cuando la app Android activa sufre un fallo o ANR, guarda automáticamente un informe completo (pila de llamadas, cronología de Activity, volcado de Task/Fragment, Logcat y captura de pantalla) en la misma carpeta de capturas.';

  @override
  String get coreCrashTimeMachine => 'Máquina del tiempo de fallos';

  @override
  String get coreAutoReconnectWithin20sAfter =>
      'Reconexión automática en 20 s tras desconexión inesperada';

  @override
  String get coreAutomaticallyRelaunchMirroringIfA =>
      'Reinicia automáticamente la duplicación si el cable USB se afloja o el Wi-Fi cae y el mismo dispositivo vuelve en línea en 20 segundos (no se activa al cerrar la ventana manualmente).';

  @override
  String get coreAutoReconnectMirroring =>
      'Reconexión automática de duplicación';

  @override
  String get coreArrangeAllActiveMirrorWindows =>
      'Organizar todas las ventanas de duplicación activas en paralelo sin superposición';

  @override
  String get coreTile => 'Mosaico';

  @override
  String get coreTileWindows => 'Organizar ventanas';

  @override
  String get coreSettingsChangedSinceThisMirror =>
      'La configuración cambió desde que inició esta duplicación — haz clic para aplicar de inmediato conservando la posición y tamaño de la ventana';

  @override
  String get coreApplyRestart => 'Aplicar y reiniciar';

  @override
  String get coreGamepad3X => 'Gamepad (3.x+)';

  @override
  String get coreStartApp3X => 'Iniciar app (3.x+)';

  @override
  String get coreVirtualDisplay3X => 'Pantalla virtual (3.x+)';

  @override
  String get coreCamera => 'Cámara';

  @override
  String get coreAudio => 'Audio';

  @override
  String get coreOnline => 'En línea';

  @override
  String get coreOffline => 'Sin conexión';

  @override
  String get coreActivate => 'Activar';

  @override
  String get coreActive => 'Activa';

  @override
  String get coreNoAdditionalScrcpyVersionsDownloaded =>
      'Aún no se han descargado versiones adicionales de scrcpy en el directorio de datos de la aplicación.';

  @override
  String coreCurrentlyUsingBuiltInRuntime(Object dir) {
    return 'Actualmente usando el entorno integrado ($dir).';
  }

  @override
  String get coreUseSystemPath => 'Usar PATH del sistema';

  @override
  String get coreUseBuiltIn => 'Usar integrado';

  @override
  String get coreInstalledIsolatedVersionsRollbackReady =>
      'Versiones aisladas instaladas (reversión lista)';

  @override
  String get coreReinstall => 'Reinstalar';

  @override
  String get coreDownloadHotUpdate => 'Descargar y actualizar';

  @override
  String get coreCancelDownload => 'Cancelar descarga';

  @override
  String get coreImportOfflineArchiveZipTar =>
      'Importar archivo sin conexión (.zip / .tar.gz)';

  @override
  String get coreCheckUpdates => 'Buscar actualizaciones';

  @override
  String get coreLeaveBlankForOfficialGithub =>
      'Dejar en blanco para usar GitHub Releases oficial';

  @override
  String get coreCustomManifestJsonOptional =>
      'Manifest JSON personalizado (opcional)';

  @override
  String get coreEGHttpsGhProxy => 'ej. https://gh-proxy.com/';

  @override
  String get coreGithubMirrorPrefixOptional =>
      'Prefijo espejo de GitHub (opcional)';

  @override
  String get coreLookupOrderCustomPathApp =>
      'Orden de búsqueda: Ruta personalizada > Datos de la app > Integrado > PATH del sistema. Las versiones descargadas se aíslan en el directorio de datos para revertir con seguridad.';

  @override
  String get coreScrcpyRuntimeUpdateOfflineImport =>
      'Actualización de entorno scrcpy e importación sin conexión';

  @override
  String get coreCustomizePrimaryAccentColorsAcross =>
      'Personaliza los colores de acento principales en botones, pestañas y elementos destacados.';

  @override
  String get coreAccentColorScheme => 'Esquema de color de acento';

  @override
  String get coreDark => 'Oscuro';

  @override
  String get coreLight => 'Claro';

  @override
  String get coreSystem => 'Sistema';

  @override
  String get coreSwitchBetweenLightDarkOr =>
      'Cambia entre tema claro, oscuro o del sistema. La barra lateral complementaria se adapta automáticamente.';

  @override
  String get coreThemeMode => 'Modo de tema';

  @override
  String get coreExitApplicationDirectly =>
      'Salir de la aplicación directamente';

  @override
  String get coreMinimizeToSystemTrayHide =>
      'Minimizar a la bandeja del sistema (ocultar de la barra de tareas)';

  @override
  String get coreAskEveryTime => 'Preguntar siempre';

  @override
  String get coreControlWhetherClickingTheClose =>
      'Controla si al pulsar el botón cerrar se pregunta, se minimiza a la bandeja del sistema o se sale directamente.';

  @override
  String get coreWhenClosingControlCenter => 'Al cerrar el Centro de control';

  @override
  String get coreFollowSystem => 'Seguir al sistema';

  @override
  String get coreSwitchInterfaceLanguageImmediatelyWithout =>
      'Cambia el idioma de la interfaz inmediatamente sin reiniciar.';

  @override
  String get coreDisplayLanguage => 'Idioma de interfaz';

  @override
  String get coreContainerFormat => 'Formato de contenedor';

  @override
  String get coreDisableIfYourDeviceIs =>
      'Desactívalo si tu dispositivo es inferior a Android 11 o solo necesitas video sin audio.';

  @override
  String get coreRecordDeviceAudioAndroid11 =>
      'Grabar audio del dispositivo (Android 11+)';

  @override
  String get coreUsesHeadlessScrcpyRecordingWith =>
      'Usa grabación scrcpy sin ventana con cierre seguro del archivo. Hereda la configuración de tasa de bits, resolución y FPS del dispositivo.';

  @override
  String get coreScreenRecordingOptions => 'Opciones de grabación de pantalla';

  @override
  String get coreWhenEnabledCapturingAScreenshot =>
      'Cuando está activo, al tomar una captura de pantalla se guarda el archivo PNG y se copia la imagen directamente al portapapeles del sistema (listo para Ctrl+V).';

  @override
  String get coreCopyScreenshotToClipboard => 'Copiar captura al portapapeles';

  @override
  String get coreCaptureSaveDirectorySaved =>
      'Carpeta de guardado de capturas actualizada';

  @override
  String get coreDefaultDesktop => 'Predeterminada (Escritorio)';

  @override
  String get coreBrowseFolder => 'Examinar carpeta...';

  @override
  String coreActiveSavePath(Object path) {
    return 'Ruta activa de guardado: $path';
  }

  @override
  String get coreCustomSaveFolderBlankDesktop =>
      'Carpeta personalizada (en blanco = Desktop/fScrcpy)';

  @override
  String get coreLeaveEmptyToSaveInto =>
      'Déjalo vacío para guardar en Desktop/fScrcpy con marcas de tiempo (YYYY-MM-DD_HH-mm-ss).';

  @override
  String get coreCaptureSaveDirectory => 'Carpeta de guardado de capturas';

  @override
  String get corePreviewGuide => 'Ver guía';

  @override
  String get coreAutomaticallyShownOnlyOnYour =>
      'Se muestra automáticamente solo en tu primera sesión de duplicación. Puedes abrirla aquí cuando quieras.';

  @override
  String get coreFirstTimeMirroringGuide => 'Guía de primera duplicación';

  @override
  String get coreAppliesUniformlyToAllDevices =>
      'Se aplica de forma uniforme a todos los dispositivos mediante --mouse-bind nativo de scrcpy. Los cambios surten efecto en la próxima sesión.';

  @override
  String get coreGlobalMouseNavigationMapping =>
      'Asignación global de navegación del ratón';

  @override
  String get coreAdbPaths => 'ADB y rutas';

  @override
  String get coreRuntimeUpdates => 'Entorno y actualizaciones';

  @override
  String get coreAppearanceColor => 'Apariencia y color';

  @override
  String get coreShortcutsControls => 'Atajos y controles';

  @override
  String get coreCaptureRecord => 'Captura y grabación';

  @override
  String get coreGeneralWindow => 'General y ventana';

  @override
  String get coreRememberMyChoiceChangeableAnytime =>
      'Recordar mi elección (se puede cambiar en el Centro de configuración)';

  @override
  String get coreStopManagedScrcpySessionsAnd =>
      'Detener las sesiones scrcpy administradas y cerrar fScrcpy (ADB Server sigue activo)';

  @override
  String get coreExitApplication => 'Salir de la aplicación';

  @override
  String get coreHideFromTaskbarAndStay =>
      'Ocultar de la barra de tareas y mantener en la bandeja del sistema; haz clic en el icono para restaurar';

  @override
  String get coreMinimizeToSystemTray => 'Minimizar a la bandeja del sistema';

  @override
  String get coreCloseFscrcpy => 'Cerrar fScrcpy';

  @override
  String get coreMirrorLogsError => 'Registros de duplicación (Error)';

  @override
  String get coreActiveMirrors => 'Duplicaciones activas';

  @override
  String get coreMirrorLogs => 'Registros de duplicación';

  @override
  String get coreOnline2 => 'En línea';

  @override
  String coreAdbServerClickToConfigure(Object address, Object source) {
    return 'ADB Server: $address ($source) · Clic para configurar';
  }

  @override
  String get coreAutoFallback => 'Alternativa automática';

  @override
  String get coreCustom => 'Personalizado';

  @override
  String get coreEnvAndroidAdbServerPort => 'Entorno (ANDROID_ADB_SERVER_PORT)';

  @override
  String get coreDefault => 'Predeterminado';

  @override
  String coreAdbDisconnected(Object endpoint) {
    return 'ADB $endpoint desconectado';
  }

  @override
  String coreReconnectingAdb(Object endpoint) {
    return 'Reconectando ADB $endpoint...';
  }

  @override
  String coreConnectingAdb(Object endpoint) {
    return 'Conectando a ADB $endpoint...';
  }

  @override
  String coreAdbConnected(Object endpoint) {
    return 'ADB $endpoint conectado';
  }

  @override
  String get coreConnect => 'Conectar';

  @override
  String get coreDeviceAddress => 'Dirección del dispositivo';

  @override
  String get coreConnectDirectlyViaAdbServer =>
      'Conectar directamente mediante el protocolo ADB Server (usa el puerto 5555 por defecto si se omite).';

  @override
  String get corePairDevice => 'Emparejar dispositivo';

  @override
  String get coreEG1921681 => 'ej. 192.168.1.25:41589';

  @override
  String get coreWirelessDebugPortOptionalAuto =>
      'Puerto de depuración inalámbrica (conexión automática opcional)';

  @override
  String get coreEG482910 => 'ej. 482910';

  @override
  String get core6DigitPairingCode => 'Código de emparejamiento de 6 dígitos';

  @override
  String get coreEG19216812 => 'ej. 192.168.1.25:37123';

  @override
  String get corePairingIpPort => 'IP y puerto de emparejamiento';

  @override
  String get coreRefreshQrCode => 'Actualizar código QR';

  @override
  String get coreWaitingForPhoneBroadcastAdb =>
      'Esperando difusión del teléfono (_adb-tls-pairing._tcp)...';

  @override
  String get coreOnPhoneDeveloperOptionsWireless =>
      'En el teléfono: Opciones de desarrollador -> Depuración inalámbrica -> Emparejar dispositivo con código QR';

  @override
  String get coreDirectIp => 'IP directa';

  @override
  String get corePairingCode => 'Código de emparejamiento';

  @override
  String get coreQrPair11 => 'Emparejar QR (11+)';

  @override
  String get coreWirelessAdbConnectPairing =>
      'Conexión y emparejamiento ADB inalámbrico';

  @override
  String get coreWaitingForScrcpyOutput => 'Esperando salida de scrcpy...';

  @override
  String get coreCollapseConsole => 'Contraer consola';

  @override
  String get coreClearFinishedSessions => 'Limpiar sesiones finalizadas';

  @override
  String get coreMirrorLogsCopied => 'Registros de duplicación copiados';

  @override
  String get coreCopySessionLogs => 'Copiar registros de la sesión';

  @override
  String get coreAutoScrollPaused => 'Desplazamiento automático pausado';

  @override
  String get coreAutoScrollEnabled => 'Desplazamiento automático activado';

  @override
  String get coreStopAll => 'Detener todo';

  @override
  String get coreStop => 'Detener';

  @override
  String get coreNoMirroringSessionsYetLive =>
      'Aún no hay sesiones de duplicación. Los registros de scrcpy en vivo aparecerán aquí al iniciar.';

  @override
  String get coreQuickFixRetry => 'Corrección rápida y reintentar';

  @override
  String get coreViewLogs => 'Ver registros';

  @override
  String coreTotalActiveMirrors(Object count) {
    return 'Total de duplicaciones activas: $count';
  }

  @override
  String get coreEGComAndroidSettings => 'ej. +com.android.settings';

  @override
  String get coreStartAppPackageOptional =>
      'Paquete de app a iniciar (opcional)';

  @override
  String get coreBlankForAutoOrE =>
      'Vacío para automático, o ej. 1080x2400/420';

  @override
  String get coreVirtualDisplaySpecOptional =>
      'Especificación de pantalla virtual (opcional)';

  @override
  String get coreCurrentScrcpyVersionIsBelow =>
      'La versión actual de scrcpy es inferior a 3.0. Actualiza en Centro de configuración -> Entorno y actualizaciones.';

  @override
  String get coreLaunchAnAppInsideAn =>
      'Inicia una aplicación dentro de una pantalla virtual aislada sin interrumpir la pantalla principal del teléfono.';

  @override
  String get coreVirtualDisplayAppWindowScrcpy =>
      'Pantalla virtual / Ventana de app (scrcpy 3.x+)';

  @override
  String get coreForceAdbForward => 'Forzar adb forward';

  @override
  String get corePowerOffOnClose => 'Apagar pantalla al cerrar';

  @override
  String get coreBorderless => 'Sin bordes';

  @override
  String get coreAlwaysOnTop => 'Siempre visible';

  @override
  String get coreShowTouchesT => 'Mostrar toques (-t)';

  @override
  String get coreStayAwakeW => 'Mantener activo (-w)';

  @override
  String get coreTurnScreenOffS => 'Apagar pantalla (-S)';

  @override
  String get coreAudioForwarding => 'Reenvío de audio';

  @override
  String get coreResetRememberedWindowSizePosition =>
      'Restablecer tamaño y posición recordados de la ventana';

  @override
  String coreSaved(Object w, Object h) {
    return 'Guardado $w×$h';
  }

  @override
  String get coreRememberWindowBounds =>
      'Recordar tamaño y posición de ventana';

  @override
  String get coreTopEdgeAutoHide => 'Autoocultar en borde superior';

  @override
  String get coreRightSideToolbar => 'Barra lateral derecha';

  @override
  String get coreUnlimitedNative => 'Sin límite (Nativa)';

  @override
  String get coreLarge1000Px => 'Grande (1000 px)';

  @override
  String get coreStandard800Px => 'Estándar (800 px)';

  @override
  String get coreCompact640Px => 'Compacta (640 px)';

  @override
  String get coreAutoFit72Height => 'Autoajuste (~72% de altura)';

  @override
  String get coreHideQuickHintBar => 'Ocultar barra de consejos rápidos';

  @override
  String get coreGotIt => 'Entendido';

  @override
  String get coreKeyboardShortcutsInsideMirrorWindow =>
      'Atajos de teclado (dentro de la ventana de duplicación)';

  @override
  String get coreWindowCompanionBarTricks =>
      'Trucos de ventana y barra lateral';

  @override
  String get coreMouseNavigationZeroLatencyNative =>
      'Navegación con ratón (nativa sin latencia)';

  @override
  String get coreQuickTipForYourFirst =>
      'Consejo rápido para tu primera sesión — ajústalo cuando quieras en Centro de configuración -> Atajos y controles.';

  @override
  String get coreMirroringControlsMouseShortcuts =>
      'Controles de duplicación y atajos de ratón';

  @override
  String get coreControlsGuide => 'Guía de controles';

  @override
  String get corePassthroughGamesShiftNav =>
      'Paso directo (Juegos / Shift+Nav)';

  @override
  String get core3ButtonRBackM => '3 botones (D:Atrás · C:Recientes)';

  @override
  String get coreStandardRBackMHome => 'Estándar (D:Atrás · C:Inicio)';

  @override
  String get coreMouseShortcuts => 'Atajos de ratón';

  @override
  String get coreInitialWindowSize => 'Tamaño inicial de ventana';

  @override
  String get coreVideoCodec => 'Códec de video';

  @override
  String get coreMaxFps => 'FPS máx.';

  @override
  String get coreVideoBitrate => 'Tasa de bits de video';

  @override
  String get coreNativeResolution => 'Resolución nativa';

  @override
  String get coreMaxSize => 'Tamaño máx.';

  @override
  String get coreBatterySaver12804mOff =>
      'Ahorro de batería (1280 · 4M · Apag.)';

  @override
  String get coreHighQualityNative16mH => 'Alta calidad (Nativa · 16M · H.265)';

  @override
  String get coreDailyDev192012m => 'Dev diario (1920 · 12M)';

  @override
  String get corePresets => 'Preajustes:';

  @override
  String coreFailed(Object label, Object e) {
    return 'Error en $label: $e';
  }

  @override
  String coreRecordingFailed(Object err) {
    return 'Error al grabar: $err';
  }

  @override
  String coreRecordingSaved(Object path) {
    return 'Grabación guardada: $path';
  }

  @override
  String coreRecordingStarted(Object path) {
    return 'Grabación iniciada: $path';
  }

  @override
  String get coreOpenCaptureFolder => 'Abrir carpeta de capturas';

  @override
  String get coreCopyToClipboard => 'Copiar al portapapeles';

  @override
  String get coreSaving => 'Guardando...';

  @override
  String coreStop2(Object duration) {
    return 'Detener ($duration)';
  }

  @override
  String get coreRecord => 'Grabar';

  @override
  String get coreCopied => 'Copiado';

  @override
  String get coreSaved2 => 'Guardado';

  @override
  String get coreCapturing => 'Capturando...';

  @override
  String get coreScreenshot => 'Captura';

  @override
  String get coreRotateScreen => 'Rotar pantalla';

  @override
  String get corePhoneScreenIsOffClick =>
      'Pantalla del teléfono apagada · Clic para encenderla';

  @override
  String get coreTurnPhoneScreenOffWhile =>
      'Apagar la pantalla del teléfono manteniendo activa la duplicación';

  @override
  String get coreScreenOff => 'Apagar pantalla';

  @override
  String get corePowerWake => 'Encender / Suspender';

  @override
  String get coreVolume => 'Volumen -';

  @override
  String get coreVolume2 => 'Volumen +';

  @override
  String get coreNotifications => 'Notificaciones';

  @override
  String get coreRecents => 'Recientes';

  @override
  String get coreHome => 'Inicio';

  @override
  String get coreBack => 'Atrás';

  @override
  String get coreQuickRemote => 'Control rápido:';

  @override
  String get coreInstallScrcpyFirst => 'Instala scrcpy primero';

  @override
  String get coreStartMirroring => 'Iniciar duplicación';

  @override
  String coreStopPid(Object pid) {
    return 'Detener (PID $pid)';
  }

  @override
  String get coreGlobalProfileWindowBoundsSaved =>
      'Perfil global (posición de ventana guardada por dispositivo)';

  @override
  String get coreMirroringConfigPresets =>
      'Configuración y preajustes de duplicación';

  @override
  String get coreOneClickHttpCaptureProxy =>
      'Interruptor de proxy HTTP de captura en un clic, barra de controles físicos y fragmentos de comandos ADB Shell.';

  @override
  String get coreShortcutsSnippetsSprint4 => 'Atajos y fragmentos (Sprint 4)';

  @override
  String get coreFixedSizeRingBufferWith =>
      'Búfer circular de tamaño fijo con actualización controlada de UI, seguimiento automático de paquete a PID, y filtros por nivel y regex.';

  @override
  String get coreLiveLogcatViewerSprint3 => 'Visor Logcat en vivo (Sprint 3)';

  @override
  String get coreBuiltOnAdbSyncBinary =>
      'Basado en el protocolo binario ADB sync con exploración de directorios, transferencia por arrastrar y soltar, progreso en vivo y cancelación.';

  @override
  String get coreVisualFileExplorerSprint3 =>
      'Explorador visual de archivos (Sprint 3)';

  @override
  String get corePackageSearchDragAndDrop =>
      'Búsqueda de paquetes, instalación de APK / Split APKs al arrastrar y soltar, exportación de APK e inspector de Activity en primer plano.';

  @override
  String get coreAppManagerSprint3 => 'Gestor de aplicaciones (Sprint 3)';

  @override
  String coreInspectionWarning(Object err) {
    return 'Aviso de inspección: $err';
  }

  @override
  String get coreTransport => 'Transporte';

  @override
  String get coreNormalizedUid => 'UID normalizado';

  @override
  String get coreDisplay => 'Pantalla';

  @override
  String get coreAndroid => 'Android';

  @override
  String get coreModel => 'Modelo';

  @override
  String get coreManufacturer => 'Fabricante';

  @override
  String get coreConnectionIdentity => 'Conexión e identidad';

  @override
  String get coreHardwareSystem => 'Hardware y sistema';

  @override
  String get coreInstallRuntime => 'Instalar entorno';

  @override
  String get coreDownloadTheLatestOfficialScrcpy =>
      'Descarga la última versión oficial de scrcpy o importa un archivo .zip local en el Centro de configuración.';

  @override
  String get coreScrcpyRuntimeNotInstalled => 'Entorno scrcpy no instalado';

  @override
  String get coreShellCommandsAreCurrentlyUnavailable =>
      'Los comandos Shell no están disponibles ahora. Revisa el cable USB o la conexión Wi-Fi.';

  @override
  String get corePleaseTapAllowUsbDebugging =>
      'Toca \"Permitir depuración USB\" en tu dispositivo Android para continuar.';

  @override
  String coreDeviceStatus(Object stateLabel) {
    return 'Estado del dispositivo: $stateLabel';
  }

  @override
  String coreCopied2(Object label, Object val) {
    return 'Copiado $label: $val';
  }

  @override
  String coreFailedToLaunchMirror(Object e) {
    return 'Error al iniciar la duplicación: $e';
  }

  @override
  String coreDisconnectFailed(Object e) {
    return 'Error al desconectar: $e';
  }

  @override
  String coreSwitchToWiFiFailed(Object e) {
    return 'Error al cambiar a Wi-Fi: $e';
  }

  @override
  String coreDisconnected(Object addr) {
    return 'Desconectado $addr';
  }

  @override
  String coreConnectedTo(Object addr) {
    return 'Conectado a $addr';
  }

  @override
  String coreEnablingTcpip5555ForAnd(Object name, Object ip) {
    return 'Habilitando tcpip 5555 para $name y conectando a $ip:5555...';
  }

  @override
  String get coreNoWlanIpDetectedConnect =>
      'No se detectó IP WLAN. Conecta el teléfono al mismo Wi-Fi y actualiza los detalles del dispositivo.';

  @override
  String get coreDeviceAlias => 'Alias del dispositivo';

  @override
  String coreAliasBindsToNormalizedHardware(Object uid) {
    return 'El alias se vincula al UID de hardware normalizado ($uid) y se mantiene entre USB y Wi-Fi. Déjalo vacío para restaurar el nombre de modelo predeterminado.';
  }

  @override
  String get coreSetDeviceAlias => 'Establecer alias del dispositivo';

  @override
  String get coreRefreshDeviceDetails => 'Actualizar detalles del dispositivo';

  @override
  String get coreRenameDeviceAlias => 'Renombrar alias del dispositivo';

  @override
  String coreDirectUsbCableConnectionSerial(Object serial) {
    return 'Conexión directa por cable USB\nSerie: $serial';
  }

  @override
  String coreDirectTcpIpWirelessConnection(Object serial) {
    return 'Conexión inalámbrica TCP/IP directa\nDirección: $serial';
  }

  @override
  String coreAutoDiscoveredViaAndroidWireless(Object serial) {
    return 'Descubierto automáticamente por Depuración inalámbrica de Android (mDNS TLS)\nID ADB: $serial';
  }

  @override
  String get coreAutoDiscoveredMdnsTls =>
      'Descubierto automáticamente (mDNS TLS)';

  @override
  String get coreAutoMdns => 'Auto mDNS';

  @override
  String get coreWiFiIp => 'IP Wi-Fi';

  @override
  String get coreAutoDiscovered => 'Autodescubierto';

  @override
  String get coreExpandCollapseConnections => 'Expandir / contraer conexiones';

  @override
  String get coreCopyDeviceId => 'Copiar ID del dispositivo';

  @override
  String coreRemovedOfflineDevice(Object name) {
    return 'Dispositivo desconectado eliminado: $name';
  }

  @override
  String get coreRemoveOfflineDevice => 'Eliminar dispositivo desconectado';

  @override
  String get coreDisconnectThisWiFiChannel => 'Desconectar este canal Wi-Fi';

  @override
  String coreLinks(Object count) {
    return '$count enlaces';
  }

  @override
  String get coreDisconnect => 'Desconectar';

  @override
  String get coreSwitchToWiFi => 'Cambiar a Wi-Fi';

  @override
  String get coreLive => 'En vivo';

  @override
  String get coreInstallScrcpy => 'Instalar scrcpy';

  @override
  String get coreStopMirroring => 'Detener duplicación';

  @override
  String get coreMirrorNow => 'Duplicar ahora';

  @override
  String get coreReconnectAdbServer => 'Reconectar ADB Server';

  @override
  String get coreOpenRuntimeSettings => 'Abrir ajustes del entorno';

  @override
  String get coreInstallTheBundledOnlineScrcpy =>
      'Instala el entorno scrcpy integrado o en línea (incluye adb) en el Centro de configuración, o indica una ruta personalizada de adb.';

  @override
  String get coreAdbEnvironmentNotFound => 'Entorno ADB no encontrado';

  @override
  String get corePlugInAUsbDevice =>
      'Conecta un dispositivo USB con depuración habilitada o emparéjalo por Wi-Fi con código QR o de emparejamiento.';

  @override
  String get coreWaitingForAndroidDevices => 'Esperando dispositivos Android';

  @override
  String get coreWaitingForAdbServer => 'Esperando a ADB Server...';

  @override
  String get coreNoDevicesDetectedConnectVia =>
      'No se detectaron dispositivos\nConecta por depuración USB o usa el emparejamiento inalámbrico arriba';

  @override
  String get coreRetry => 'Reintentar';

  @override
  String get coreConnectingToAdbServer => 'Conectando a ADB Server...';

  @override
  String coreConnectedDirectlyToAdbServer(Object endpoint) {
    return 'Conectado directamente a ADB Server ($endpoint)';
  }

  @override
  String get coreShortcuts => 'Atajos';

  @override
  String get coreFiles => 'Archivos';

  @override
  String get coreApps => 'Aplicaciones';

  @override
  String get coreOverviewMirror => 'Resumen y duplicación';

  @override
  String get coreH264BestCompat => 'H.264 (Mejor compatibilidad)';

  @override
  String get coreUnknown => 'Desconocido';

  @override
  String get coreAuthorizing => 'Autorizando';

  @override
  String get coreUnauthorized => 'No autorizado';

  @override
  String get coreOffline2 => 'Desconectado';

  @override
  String get coreOnline3 => 'En línea';

  @override
  String get coreMissing => 'No configurado';

  @override
  String get coreSystemPath => 'PATH del sistema';

  @override
  String get coreBuiltIn => 'Integrado';

  @override
  String get coreAppDataDir => 'Datos de la app';

  @override
  String get coreCustomPath => 'Ruta personalizada';

  @override
  String get coreNotReady => 'No listo';

  @override
  String get coreNotFound => 'No encontrado';

  @override
  String get coreNotInstalled => 'No instalado';

  @override
  String get coreDetecting => 'Detectando...';

  @override
  String get coreBrowse => 'Examinar...';

  @override
  String get coreClear => 'Limpiar';

  @override
  String get coreDismiss => 'Descartar';

  @override
  String get coreCopy => 'Copiar';

  @override
  String get coreSave => 'Guardar';

  @override
  String get coreCancel => 'Cancelar';

  @override
  String get coreClose => 'Cerrar';

  @override
  String get coreBackToDevices => 'Volver a Dispositivos';

  @override
  String get coreSettingsCenter => 'Centro de configuración';

  @override
  String get coreDoubleClickToCast => 'Doble clic para duplicar';

  @override
  String get coreDevices => 'Dispositivos';

  @override
  String get coreWirelessQrPair => 'Inalámbrico / QR';

  @override
  String coreScreenshotCopiedSaved(Object path) {
    return 'Captura copiada al portapapeles y guardada: $path';
  }

  @override
  String coreScreenshotSaved(Object path) {
    return 'Captura guardada: $path';
  }

  @override
  String coreCloseDialogBodyActive(Object activeMirrors) {
    return 'Hay $activeMirrors sesión(es) de duplicación activa(s). Elige si deseas minimizar a la bandeja del sistema (manteniendo activa la duplicación) o salir por completo.';
  }

  @override
  String get coreCloseDialogBodyIdle =>
      'Elige cómo debe comportarse fScrcpy al cerrar el centro de control principal:';

  @override
  String coreBatteryLevel(Object level) {
    return 'Batería $level%';
  }

  @override
  String coreLatestReleaseUpdateAvailable(Object ver) {
    return 'Última versión: scrcpy v$ver (Actualización disponible)';
  }

  @override
  String coreLatestReleaseUpToDate(Object ver) {
    return 'Última versión: scrcpy v$ver (Actualizado)';
  }

  @override
  String shellDropApkFilesOrRegular(Object deviceName) {
    return 'Suelta archivos .apk o archivos normales para enviarlos a $deviceName.';
  }

  @override
  String get shellNothingToTransfer => 'Nada que transferir';

  @override
  String shellDiscoversApkFilesInsideDropped(Object deviceName) {
    return 'Busca archivos .apk dentro de las carpetas soltadas para $deviceName.';
  }

  @override
  String shellDropToScanFolderS(Object directoryCount) {
    return 'Suelta para analizar $directoryCount carpeta(s) en busca de APK';
  }

  @override
  String shellPushToSdcardDownloadPure(Object deviceName) {
    return 'Enviar a $deviceName · /sdcard/Download (ADB sync puro)';
  }

  @override
  String shellDropToSendFiles(Object regularFileCount) {
    return 'Suelta para enviar $regularFileCount archivos';
  }

  @override
  String shellDropToSend(Object firstRegularFileName) {
    return 'Suelta para enviar $firstRegularFileName';
  }

  @override
  String shellTargetDeviceRDOverwrite(Object deviceName) {
    return 'Dispositivo destino: $deviceName (-r -d sobrescribir y degradar)';
  }

  @override
  String shellDropToInstallApkFiles(Object apkCount) {
    return 'Suelta para instalar $apkCount archivos APK';
  }

  @override
  String shellDropToInstall(Object firstApkName) {
    return 'Suelta para instalar $firstApkName';
  }

  @override
  String shellTargetDeviceFilesSdcardDownload(Object deviceName) {
    return 'Dispositivo destino: $deviceName · archivos -> /sdcard/Download';
  }

  @override
  String shellDropToInstallApkS(Object apkCount, Object regularFileCount) {
    return 'Suelta para instalar $apkCount APK y enviar $regularFileCount archivo(s)';
  }

  @override
  String get shellApkFilesInstallAutomaticallyOther =>
      'Los archivos .apk se instalan automáticamente · los demás van a /sdcard/Download';

  @override
  String get shellPleaseWaitUntilTheActive =>
      'Espera a que finalice la instalación o transferencia actual.';

  @override
  String get shellProcessingDroppedItems => 'Procesando elementos soltados...';

  @override
  String get shellAlignAsAdb => 'Alinear ADB de AS';

  @override
  String get shellAdbConflict => 'Conflicto ADB';

  @override
  String shellAdbDiffersFromAndroidStudio(Object activeVer, Object studioVer) {
    return 'El ADB actual difiere del de Android Studio ($activeVer vs $studioVer).\nHaz clic para abrir Configuración y alinear en un clic.';
  }

  @override
  String shellAndroidStudioCompanionBridgeReady(Object port) {
    return 'Puente complementario de Android Studio listo (puerto $port). Haz clic para instalar el plugin de AS en un clic.';
  }

  @override
  String shellAndroidStudioCompanionConnectedClick(Object ideName) {
    return 'Complemento de Android Studio conectado ($ideName). Haz clic para ver detalles.';
  }

  @override
  String get shellDismiss => 'Ocultar';

  @override
  String get shellDetails => 'Detalles';

  @override
  String get shellDownload => 'Descargar';

  @override
  String get shellRestartUpdate => 'Reiniciar y actualizar';

  @override
  String get shellOpenPackage => 'Abrir paquete';

  @override
  String shellRestartingToApplyV(Object version) {
    return 'Reiniciando para aplicar v$version...';
  }

  @override
  String shellFscrcpyVIsReadyRestart(Object version) {
    return 'fScrcpy v$version está listo — reinicia para actualizar en el sitio.';
  }

  @override
  String shellStagingInstallFreeUpdateV(Object version) {
    return 'Preparando actualización sin instalador v$version...';
  }

  @override
  String shellVerifyingSha256ForV(Object version) {
    return 'Verificando SHA-256 para v$version...';
  }

  @override
  String shellDownloadingFscrcpyV(Object version, Object pct) {
    return 'Descargando fScrcpy v$version... $pct';
  }

  @override
  String get shellInstall => 'Instalar';

  @override
  String get shellManage => 'Gestionar';

  @override
  String get shell1ClickOfflineInstallFor =>
      'Instalación sin conexión en 1 clic: duplicación en barra, DeepLink en margen, salto PSI y adjuntar depurador.';

  @override
  String get shellClickToInspectSyncedProjects =>
      'Haz clic para inspeccionar proyectos sincronizados o gestionar la instalación del plugin.';

  @override
  String get shellAndroidStudioCompanionPlugin =>
      'Plugin complementario de Android Studio';

  @override
  String shellAndroidStudioConnected(Object ideName) {
    return 'Android Studio conectado · $ideName';
  }

  @override
  String get shellDismissForNow => 'Descartar por ahora';

  @override
  String get shell1ClickInstall => 'Instalar en 1 clic';

  @override
  String get shellUnlockAsToolbar1Click =>
      'Desbloquea duplicación de altos FPS en la barra de AS, lanzamiento de Activity/DeepLink en el editor, salto PSI al código y adjuntar depurador en 1 clic.';

  @override
  String get shellAndroidStudioCompanionPlugin87 =>
      'Plugin complementario de Android Studio (87 KB · Instalación sin conexión en 1 clic)';

  @override
  String get shell1ClickInstallPsiJump =>
      'Instalación 1 clic · Salto PSI y depuración';

  @override
  String shellConnected(Object ideName) {
    return 'Conectado · $ideName';
  }

  @override
  String get shellAsCompanionPlugin => 'Plugin AS';

  @override
  String shellCrashTimeMachine(Object length) {
    return 'Máquina del tiempo de fallos ($length)';
  }

  @override
  String get shellInspectPsiJump => 'Inspeccionar / Salto PSI';

  @override
  String get shellText => '; ';

  @override
  String get shellCompleted => 'Completado';

  @override
  String shellFailed(Object length, Object first) {
    return '$length con error ($first)';
  }

  @override
  String shellSentFileSToSdcard(Object pushedFiles) {
    return 'se enviaron $pushedFiles archivo(s) a /sdcard/Download';
  }

  @override
  String shellInstalledApkS(Object installedApks) {
    return 'se instalaron $installedApks APK';
  }

  @override
  String shellInstallingApk(Object v0, Object length, Object name) {
    return 'Instalando APK ($v0/$length): $name...';
  }

  @override
  String shellInstallingSplitApks(Object length) {
    return 'Instalando $length Split APKs...';
  }

  @override
  String shellInstalling(Object first) {
    return 'Instalando $first...';
  }

  @override
  String shellTransferringSdcardDownload(
    Object v0,
    Object length,
    Object name,
  ) {
    return 'Transfiriendo ($v0/$length): $name -> /sdcard/Download...';
  }

  @override
  String get shellPreparingDroppedFiles => 'Preparando archivos soltados...';

  @override
  String get shellNoInstallableApksOrUploadable =>
      'No se encontraron APK instalables ni archivos transferibles.';

  @override
  String get shellADragAndDropTransfer =>
      'Ya hay una transferencia por arrastrar y soltar en curso.';

  @override
  String get settingsProbeFailed => 'Error de detección';

  @override
  String get settingsReScan => 'Volver a detectar';

  @override
  String get settingsRestoreAutoAdb => 'Restaurar ADB automático';

  @override
  String get settingsAlignWithAndroidStudioAdb =>
      'Alinear con ADB de Android Studio';

  @override
  String get settingsAndroidStudioSdkAdb => 'ADB del SDK de Android Studio';

  @override
  String get settingsFscrcpyActiveAdb => 'ADB activo de fScrcpy';

  @override
  String get settingsPreventsAdbServerVersionMismatch =>
      'Evita que \"adb server version mismatch; killing...\" desconecte las sesiones de depuración, Logcat y Profiler en Android Studio.';

  @override
  String get settingsAndroidStudioAdbAlignmentGuard =>
      'Protección de alineación ADB con Android Studio';

  @override
  String get settingsNotAvailable => 'No disponible';

  @override
  String get settingsNoLocalAndroidStudioSdk =>
      'No se detectó ningún SDK local de Android Studio';

  @override
  String get settingsScanningAndroidStudioSdk =>
      'Analizando SDK de Android Studio...';

  @override
  String get settingsVersionsMatchDifferentBinaryPath =>
      'Versiones coincidentes (ruta de binario distinta)';

  @override
  String get settingsPlatformToolsVersionDiffersRecommended =>
      'La versión de Platform-Tools difiere (se recomienda alinear)';

  @override
  String get settingsProtocolConflictWillKillShared =>
      'Conflicto de protocolo (reiniciará el ADB Server compartido)';

  @override
  String get settingsAlignedWithAndroidStudioConflict =>
      'Alineado con Android Studio (sin conflictos)';

  @override
  String get settingsOneClickInstallGuide => 'Guía de instalación en 1 clic';

  @override
  String get settingsManageConnectedIdePlugin =>
      'Gestionar IDE conectado y plugin';

  @override
  String settingsNotConnectedLocalBridgePort(Object port) {
    return 'No conectado · Puerto puente local $port';
  }

  @override
  String get settingsLightweight87KbIdeCompanion =>
      'Complemento ligero de 87 KB para sincronización multiproyecto, duplicación de altos FPS en barra, lanzamiento de Activity/DeepLink, salto PSI al código y adjuntar depurador en 1 clic.';

  @override
  String get settingsAndroidStudioCompanionPlugin =>
      'Plugin complementario de Android Studio';

  @override
  String get settingsSaveReProbe => 'Guardar y detectar';

  @override
  String get settingsCustomScrcpyPath => 'Ruta personalizada de scrcpy';

  @override
  String get settingsCustomAdbPath => 'Ruta personalizada de adb';

  @override
  String get settingsLeaveBlankToResolveAutomatically =>
      'Dejar en blanco para resolver automáticamente: Datos de la app -> Integrado -> PATH del sistema.';

  @override
  String get settingsExecutablePathOverrides =>
      'Rutas personalizadas de ejecutables';

  @override
  String get settingsResetDefault5037 => 'Restablecer predeterminado (5037)';

  @override
  String get settingsTestConnection => 'Probar conexión';

  @override
  String get settingsSaveReconnect => 'Guardar y reconectar';

  @override
  String get settingsReusesHealthyAdbServersLike =>
      'Reutiliza automáticamente instancias saludables de ADB Server (como Android Studio); solo cambia a 5038+ si un proceso ajeno a ADB ocupa el puerto.';

  @override
  String get settingsAutoSwitchToAFree =>
      'Cambiar automáticamente a un puerto libre si el puerto local está ocupado';

  @override
  String get settingsAdbServerPort165535 => 'Puerto de ADB Server (1-65535)';

  @override
  String get settingsAdbServerHostOptional => 'Host de ADB Server (opcional)';

  @override
  String settingsActiveEndpoint(Object address, Object source) {
    return 'Punto de conexión activo: $address ($source)';
  }

  @override
  String get settingsLeaveBlankToInheritAndroid =>
      'Déjalo vacío para heredar ANDROID_ADB_SERVER_PORT (o 127.0.0.1:5037 por defecto). Se propaga automáticamente a adb CLI, duplicación scrcpy y grabación de pantalla.';

  @override
  String get settingsAdbServerHostPort => 'Host y puerto de ADB Server';

  @override
  String get settingsSyncClipboard => 'Sincronizar portapapeles';

  @override
  String get settingsNotifications => 'Notificaciones';

  @override
  String get settingsVolume => 'Volumen + / -';

  @override
  String get settingsToggleFullscreen => 'Alternar pantalla completa';

  @override
  String get settingsWakePhoneScreen => 'Encender pantalla del teléfono';

  @override
  String get settingsPhoneScreenOff => 'Apagar pantalla del teléfono';

  @override
  String get settingsRecents => 'Recientes';

  @override
  String get settingsRecentsAppSwitch => 'Recientes / Cambiar app';

  @override
  String get settingsShiftSide4 => 'Shift + Botón lateral 4';

  @override
  String get settingsHome => 'Inicio';

  @override
  String get settingsShiftMiddleClick => 'Shift + Clic central';

  @override
  String get settingsBack => 'Atrás';

  @override
  String get settingsShiftRightClick => 'Shift + Clic derecho';

  @override
  String get settingsForwardDirectlyToAndroidApp =>
      'Enviar directamente a la app o juego de Android';

  @override
  String get settingsRightMiddleClick => 'Clic derecho / central';

  @override
  String get settingsExpandNotifications => 'Desplegar notificaciones';

  @override
  String get settingsShiftMiddleSide5 => 'Shift + Central / Lateral 5';

  @override
  String get settingsShiftRightSide4 => 'Shift + Derecho / Lateral 4';

  @override
  String get settingsRecentsAppSwitch2 => 'Recientes / Cambiar app';

  @override
  String get settingsMiddleClick => 'Clic central';

  @override
  String get settingsBackOrWakeScreen => 'Atrás (o encender pantalla)';

  @override
  String get settingsRightClick => 'Clic derecho';

  @override
  String get settingsSavesIntoTimemachineDevicePackage =>
      'Se guarda en timemachine_<Device>_<Package>_<Time>/ dentro de la carpeta de capturas superior';

  @override
  String get settingsWindowsSupportsUniversalCfDib =>
      'Windows admite pegado universal CF_DIB + PNG sin pérdida';

  @override
  String get settingsSavePath => 'Ruta de guardado';

  @override
  String get settingsHandingOffToUpdaterRestarting =>
      'Transfiriendo al actualizador y reiniciando...';

  @override
  String get settingsExtractingIntoIsolatedStagingDirectory =>
      'Extrayendo en directorio temporal aislado...';

  @override
  String get settingsVerifyingSha256Checksum =>
      'Verificando suma de comprobación SHA-256...';

  @override
  String settingsDownloadingMb(Object rxMb, Object totalMb, Object pct) {
    return 'Descargando... $rxMb / $totalMb MB ($pct%)';
  }

  @override
  String get settingsViewReleaseNotesOnGithub =>
      'Ver notas de la versión en GitHub';

  @override
  String get settingsDownloadUpdate => 'Descargar actualización';

  @override
  String get settingsRestartUpdate => 'Reiniciar y actualizar';

  @override
  String get settingsCheckForUpdates => 'Buscar actualizaciones';

  @override
  String get settingsReceiveEarlyAccessToBeta =>
      'Recibe acceso anticipado a las versiones -beta y -rc publicadas en GitHub Releases.';

  @override
  String get settingsIncludeBetaPreReleaseBuilds =>
      'Incluir versiones Beta / Preliminares';

  @override
  String get settingsCheckForUpdatesAutomaticallyOn =>
      'Buscar actualizaciones automáticamente al iniciar';

  @override
  String get settingsAlreadyUpToDate => 'Ya estás en la última versión';

  @override
  String settingsCurrent(Object display, Object modeBadge) {
    return 'Actual: $display · $modeBadge';
  }

  @override
  String get settingsDownloadsTheVerifiedPortableRelease =>
      'Descarga el archivo portátil verificado con comprobación SHA-256, reemplaza los archivos en el sitio al reiniciar (conservando portable.flag y portable_data/) y revierte automáticamente ante errores.';

  @override
  String get settingsAppAutoUpdateInstallFree =>
      'Actualización automática de la app (sin instalador)';

  @override
  String get settingsReadOnlyDirFallback =>
      'Modo alternativo (directorio solo lectura)';

  @override
  String get settingsInstallFreeInPlaceSwap =>
      'Reemplazo en sitio sin instalador';

  @override
  String settingsCannotReachAdbServerAt(Object address, Object e) {
    return 'No se puede conectar con ADB Server en $address: $e';
  }

  @override
  String settingsConnectedToAdbServerAt(Object address, Object version) {
    return 'Conectado a ADB Server en $address (protocolo v$version)';
  }

  @override
  String get settingsInvalidPortNumber165535 =>
      'Número de puerto no válido (1-65535).';

  @override
  String settingsAdbServerEndpointSavedReconnecting(Object address) {
    return 'Dirección de ADB Server guardada ($address), reconectando...';
  }

  @override
  String get settingsInvalidPortNumberPleaseEnter =>
      'Número de puerto no válido. Ingresa un entero entre 1 y 65535.';

  @override
  String get settingsRestoredAutomaticAdbResolution =>
      'Resolución automática de ADB restablecida.';

  @override
  String settingsAlignedWithAndroidStudioAdb(Object studioAdbPath) {
    return 'Alineado con ADB de Android Studio: $studioAdbPath';
  }

  @override
  String get toolsPressEnterAutomaticallyAfterInput =>
      'Pulsar Enter automáticamente tras escribir';

  @override
  String get toolsMaskValueInListClick =>
      'Ocultar valor en la lista (clic en el ojo para mostrar)';

  @override
  String get toolsPasswordOptionalEnablesOneClick =>
      'Contraseña (opcional, permite rellenar Cuenta -> Tab -> Contraseña en 1 clic)';

  @override
  String get toolsSupportsAsciiChineseEmojiAnd =>
      'Admite ASCII, chino, emojis y texto multilínea';

  @override
  String get toolsTextContent => 'Contenido de texto';

  @override
  String get toolsAccountPhoneEmail => 'Cuenta / Teléfono / Correo';

  @override
  String get toolsEGChineseAddressJson =>
      'ej. Dirección de prueba / Payload JSON';

  @override
  String get toolsEGQaMainAccount => 'ej. Cuenta principal de QA';

  @override
  String get toolsTemplateName => 'Nombre de la plantilla';

  @override
  String get toolsEditTemplate => 'Editar plantilla';

  @override
  String get toolsAddTestTextAccount => 'Añadir texto de prueba / cuenta';

  @override
  String get toolsAdbShellCommand => 'Comando ADB Shell';

  @override
  String get toolsEGClearAppCache => 'ej. Borrar caché de la app';

  @override
  String get toolsSnippetName => 'Nombre del fragmento';

  @override
  String get toolsSaveShellSnippet => 'Guardar fragmento Shell';

  @override
  String get toolsDelete => 'Eliminar';

  @override
  String get toolsEdit => 'Editar';

  @override
  String get toolsCopiedToClipboard => 'Copiado al portapapeles';

  @override
  String get toolsCopyToPcClipboard => 'Copiar al portapapeles del PC';

  @override
  String get toolsReveal => 'Mostrar';

  @override
  String get toolsHide => 'Ocultar';

  @override
  String get toolsInput => 'Escribir';

  @override
  String get toolsPass => 'Clave';

  @override
  String get toolsUser => 'Usuario';

  @override
  String get toolsFillBoth => 'Rellenar ambos';

  @override
  String get toolsChineseText => 'Texto en chino';

  @override
  String get toolsOtp884888 => 'OTP 884888';

  @override
  String get toolsQuickSamples => 'Ejemplos rápidos:';

  @override
  String get toolsNoTemplatesInThisCategory =>
      'No hay plantillas en esta categoría.';

  @override
  String get toolsAll => 'Todo';

  @override
  String get toolsTipStartMirroringForAutomatic =>
      'Consejo: inicia la duplicación para pegar chino/emojis automáticamente';

  @override
  String get toolsSaveAsTemplate => 'Guardar como plantilla';

  @override
  String get toolsClearPhoneField => 'Limpiar campo del teléfono';

  @override
  String get toolsAutoEnter => 'Auto Enter';

  @override
  String get toolsSend => 'Enviar';

  @override
  String get toolsTestAccountPhoneChineseText =>
      'Cuenta de prueba, teléfono, texto, JSON o URL...';

  @override
  String get toolsInstantInputTypeSendTo =>
      'Entrada instantánea (escribe y envía al campo activo del teléfono)';

  @override
  String get toolsAddTemplate => 'Añadir plantilla';

  @override
  String get toolsTypeAsciiPasswordsDirectlyEven =>
      'Escribe ASCII/contraseñas directamente (incluso si se bloquea el pegado) o pega texto Unicode/emojis mediante el portapapeles de la duplicación activa.';

  @override
  String get toolsQuickTestTextAccountLibrary =>
      'Biblioteca rápida de textos y cuentas de prueba';

  @override
  String get toolsOutputCopied => 'Salida copiada';

  @override
  String get toolsCopyOutput => 'Copiar salida';

  @override
  String get toolsOutput => 'Salida';

  @override
  String get toolsRun => 'Ejecutar';

  @override
  String get toolsSaveSnippet => 'Guardar fragmento';

  @override
  String get toolsExecuteShellCommandsDirectlyOver =>
      'Ejecuta comandos Shell directamente por ADB 5037 y guarda fragmentos reutilizables.';

  @override
  String get toolsAdbShellCustomSnippets =>
      'ADB Shell y fragmentos personalizados';

  @override
  String get toolsLaunch => 'Abrir';

  @override
  String get toolsDispatchCustomSchemeOrHttps =>
      'Envía esquemas personalizados o App Links HTTPS directamente al teléfono.';

  @override
  String get toolsDeeplinkIntentLauncher => 'Lanzador DeepLink / Intent';

  @override
  String get toolsAutoClearManagedDeviceProxies =>
      'Borrar automáticamente los proxies del dispositivo al salir de fScrcpy';

  @override
  String get toolsClear => 'Limpiar';

  @override
  String get toolsApply => 'Aplicar';

  @override
  String get toolsPort => 'Puerto';

  @override
  String get toolsProxyHostIp => 'IP del host proxy';

  @override
  String get toolsPortPresets => 'Puertos preajustados:';

  @override
  String get toolsHostLanIp => 'IP LAN del host:';

  @override
  String get toolsDirect => 'Directo';

  @override
  String get toolsActive => 'Activo';

  @override
  String get toolsSetsDeviceGlobalHttpProxy =>
      'Configura el proxy HTTP global del dispositivo detectando la IP LAN del host y con limpieza automática opcional al salir.';

  @override
  String get toolsSafeHttpCaptureProxy => 'Proxy HTTP de captura seguro';

  @override
  String get toolsAnimation => 'Animación:';

  @override
  String get toolsAuto => 'Auto';

  @override
  String get toolsDarkMode => 'Modo oscuro:';

  @override
  String get toolsKillForegroundStateRestoreTest =>
      'Matar primer plano (prueba de restauración de estado)';

  @override
  String get toolsForceRtlLayout => 'Forzar diseño RTL';

  @override
  String get toolsShowTouches => 'Mostrar toques';

  @override
  String get toolsPointerLocation => 'Ubicación del puntero';

  @override
  String get toolsGpuOverdraw => 'Sobredibujado GPU';

  @override
  String get toolsLayoutBounds => 'Límites de diseño';

  @override
  String get toolsOneClickUiDebuggingLifecycle =>
      'Depuración de UI y pruebas de ciclo de vida en un clic por ADB 5037.';

  @override
  String get toolsDeveloperOptionsQuickMatrix =>
      'Matriz rápida de opciones de desarrollador';

  @override
  String get toolsRefresh => 'Actualizar';

  @override
  String get toolsCopyActivity => 'Copiar Activity';

  @override
  String get toolsAttach => 'Adjuntar';

  @override
  String toolsAttachAndroidStudioDebuggerTo(Object foregroundPackage) {
    return 'Adjuntar el depurador de Android Studio a $foregroundPackage';
  }

  @override
  String get toolsOpenInAs => 'Abrir en AS';

  @override
  String get toolsOpenForegroundActivityViaAndroid =>
      'Abrir la Activity en primer plano mediante el índice PSI de Android Studio';

  @override
  String get toolsUnknown => 'Desconocido';

  @override
  String get toolsForeground => 'Primer plano: ';

  @override
  String toolsDeviceIsNotReady(Object label) {
    return 'El dispositivo no está listo ($label).';
  }

  @override
  String get toolsAttachDebuggerFailed => 'Error al adjuntar depurador';

  @override
  String toolsAttachedAndroidStudioDebuggerTo(Object pkg) {
    return 'Depurador de Android Studio adjuntado a $pkg';
  }

  @override
  String get toolsFailedToOpenInIde => 'Error al abrir en el IDE';

  @override
  String get toolsUrl => 'URL';

  @override
  String get toolsCodeToken => 'Código / Token';

  @override
  String get toolsText => 'Texto';

  @override
  String get toolsAccount => 'Cuenta';

  @override
  String get toolsSentSelectAllDeleteTo =>
      'Se envió seleccionar todo y borrar al campo activo';

  @override
  String get toolsCopiedToPcClipboardStart =>
      'Copiado al portapapeles del PC. Inicia la duplicación para pegar credenciales Unicode automáticamente.';

  @override
  String toolsFilledCredentialsAccountTabPassword(Object name) {
    return 'Credenciales rellenadas \"$name\" (Cuenta -> Tab -> Contraseña)';
  }

  @override
  String toolsCopiedToPcClipboardUnicode(Object tag) {
    return 'Copiado $tag al portapapeles del PC (Unicode requiere duplicación activa para pegado automático; inicia duplicación o pulsa Ctrl+V en la ventana)';
  }

  @override
  String toolsSyncedViaActiveMirroringPasted(Object tag) {
    return 'Sincronizado mediante duplicación activa y pegado $tag';
  }

  @override
  String toolsPastedViaAndroidClipboard(Object tag) {
    return 'Pegado $tag mediante el portapapeles de Android';
  }

  @override
  String toolsSentViaDirectAdbInput(Object tag) {
    return 'Enviado $tag por entrada directa ADB';
  }

  @override
  String toolsSentToBackgroundKilledProcess(Object pkg) {
    return 'Se envió $pkg a segundo plano y se terminó el proceso. Reábrela desde Recientes para probar la restauración.';
  }

  @override
  String get toolsNoForegroundPackageDetectedRefresh =>
      'No se detectó ningún paquete en primer plano. Actualiza primero.';

  @override
  String get toolsDeeplinkDispatched => 'DeepLink enviado';

  @override
  String get toolsHttpProxyClearedDirectConnection =>
      'Proxy HTTP borrado (conexión directa)';

  @override
  String toolsHttpProxyApplied(Object endpoint) {
    return 'Proxy HTTP aplicado: $endpoint';
  }

  @override
  String get toolsPleaseEnterAValidProxy =>
      'Ingresa un host y puerto de proxy válidos (1-65535).';

  @override
  String get appsInternalDir => 'Dir. interno';

  @override
  String get appsExternalDir => 'Dir. externo';

  @override
  String get appsLoadingPackageMetadata => 'Cargando metadatos del paquete...';

  @override
  String appsAllGrantedPermissions(Object length) {
    return 'Todos los permisos concedidos ($length)';
  }

  @override
  String get appsSystemFixed => 'Fijo del sistema';

  @override
  String get appsRevokeAll => 'Revocar todos';

  @override
  String get appsGrantAll => 'Conceder todos';

  @override
  String appsRuntimePermissions(Object length, Object length1) {
    return 'Permisos en tiempo de ejecución ($length/$length1)';
  }

  @override
  String get appsSupportsSingleApkSplitApks =>
      'Admite APK único, Split APKs e instalación por lotes.';

  @override
  String appsDropToInstallApkS(Object apkCount, Object directoryCount) {
    return 'Suelta para instalar $apkCount APK + $directoryCount carpeta(s)';
  }

  @override
  String get appsAutomaticallyDiscoversApkFilesInside =>
      'Detecta automáticamente archivos .apk dentro de las carpetas soltadas.';

  @override
  String get appsAutoDetectsSplitApksVs =>
      'Detecta automáticamente entre Split APKs o instalación secuencial por lotes.';

  @override
  String get appsInstallsImmediatelyWithOverwriteDowngrade =>
      'Instala de inmediato permitiendo sobrescritura y degradación (-r -d).';

  @override
  String appsNonApkFileSWill(Object otherCount) {
    return 'Se ignorarán automáticamente $otherCount archivo(s) que no son APK.';
  }

  @override
  String get appsSupportsSingleApkSplitApks2 =>
      'Admite APK único, Split APKs, lotes de APK o carpetas con APK.';

  @override
  String get appsDropToInstallApk => 'Suelta para instalar APK';

  @override
  String get appsDropApkFileSOr =>
      'Suelta archivo(s) .apk o una carpeta que contenga archivos .apk.';

  @override
  String get appsUnsupportedFileType => 'Tipo de archivo no compatible';

  @override
  String get appsWaitForTheActiveInstall =>
      'Espera a que termine la instalación activa antes de soltar nuevos archivos.';

  @override
  String get appsInstallationInProgress => 'Instalación en curso';

  @override
  String get appsNoMatchingPackages => 'No hay paquetes coincidentes';

  @override
  String get appsClearData => 'Borrar datos';

  @override
  String get appsForceStop => 'Forzar cierre';

  @override
  String get appsBrowse => 'Examinar...';

  @override
  String get appsDragDropApkFilesSplit =>
      'Arrastra y suelta archivos .apk, Split APKs o una carpeta con APK aquí para instalar';

  @override
  String get appsRefresh => 'Actualizar';

  @override
  String get appsInstallApk => 'Instalar APK';

  @override
  String get appsPickOrDragAndDrop =>
      'Elige o arrastra y suelta .apk / Split APKs en cualquier parte de esta pestaña';

  @override
  String get appsGridView => 'Vista de cuadrícula';

  @override
  String get appsListView => 'Vista de lista';

  @override
  String get appsSystem => 'Sistema';

  @override
  String get appsUser => 'Usuario';

  @override
  String appsSearchAppNamePackageOr(Object length, Object length1) {
    return 'Buscar nombre, paquete o ruta APK ($length/$length1)...';
  }

  @override
  String appsDeviceIsNotReady(Object label) {
    return 'El dispositivo no está listo ($label).';
  }

  @override
  String get appsUninstall => 'Desinstalar';

  @override
  String get appsClearData2 => 'Borrar datos';

  @override
  String get appsCopyPackage => 'Copiar paquete';

  @override
  String get appsInternalDirDebugRoot => 'Dir. interno (Debug/Root)';

  @override
  String get appsExternalDataDir => 'Dir. de datos externo';

  @override
  String get appsCopied => 'Copiado';

  @override
  String get appsMoreActions => 'Más acciones';

  @override
  String get appsPackageInfo => 'Info del paquete';

  @override
  String get appsExportApk => 'Exportar APK';

  @override
  String get appsForceStop2 => 'Forzar cierre';

  @override
  String get appsLaunchApp => 'Abrir app';

  @override
  String get appsUser2 => 'Usuario';

  @override
  String get appsSystem2 => 'Sistema';

  @override
  String get appsTop => 'ACTIVA';

  @override
  String get appsUninstall2 => 'Desinstalar';

  @override
  String get appsInternalDataDirDebugRoot =>
      'Dir. de datos interno (Debug / Root)';

  @override
  String get appsExternalDataDir2 => 'Dir. de datos externo';

  @override
  String get appsOpenAppDirectory => 'Abrir directorio de la app';

  @override
  String appsForceStopped(Object pkg) {
    return 'Cierre forzado de $pkg';
  }

  @override
  String appsLaunched(Object pkg) {
    return 'Se inició $pkg';
  }

  @override
  String appsUninstalled(Object pkg) {
    return 'Se desinstaló $pkg';
  }

  @override
  String get appsUninstall3 => 'Desinstalar';

  @override
  String appsUninstallFrom(Object pkg, Object displayName) {
    return '¿Desinstalar \"$pkg\" de $displayName?';
  }

  @override
  String get appsUninstallApp => 'Desinstalar aplicación';

  @override
  String appsClearedDataFor(Object pkg) {
    return 'Datos borrados de $pkg';
  }

  @override
  String get appsClearData3 => 'Borrar datos';

  @override
  String appsClearAllLocalStorageAnd(Object pkg) {
    return '¿Borrar todo el almacenamiento local y la caché de \"$pkg\"?';
  }

  @override
  String get appsClearAppData => 'Borrar datos de la app';

  @override
  String appsExportFailed(Object e) {
    return 'Error al exportar: $e';
  }

  @override
  String appsExportedApkMb(Object packageName, Object mb) {
    return 'Exportado $packageName.apk ($mb MB)';
  }

  @override
  String appsExportingApk(Object packageName) {
    return 'Exportando $packageName.apk...';
  }

  @override
  String get appsApkInstallErrors => 'Errores de instalación de APK';

  @override
  String appsInstallFinishedSucceededFailed(Object succeeded, Object length) {
    return 'Instalación finalizada: $succeeded con éxito, $length con error.';
  }

  @override
  String appsBatchInstallFinishedApkS(Object succeeded, Object ignoredNote) {
    return 'Instalación por lotes finalizada: ¡$succeeded APK instalado(s)!$ignoredNote';
  }

  @override
  String appsInstalledSplitApksSuccessfully(Object length, Object ignoredNote) {
    return '¡Se instalaron $length Split APKs con éxito!$ignoredNote';
  }

  @override
  String appsInstalledSuccessfully(Object first, Object ignoredNote) {
    return '¡Se instaló $first con éxito!$ignoredNote';
  }

  @override
  String appsIgnoredNonApk(Object ignoredCount) {
    return ' (se ignoraron $ignoredCount no APK)';
  }

  @override
  String appsStreaming(Object label) {
    return 'Enviando $label...';
  }

  @override
  String appsStreaming2(
    Object label,
    Object pct,
    Object sentBytes,
    Object totalBytes,
    Object speed,
  ) {
    return 'Enviando $label · $pct% ($sentBytes/$totalBytes$speed)';
  }

  @override
  String appsVerifyingInstallingConfirmOnPhone(Object label) {
    return 'Verificando e instalando $label (confirma en el teléfono si se solicita)...';
  }

  @override
  String appsInstalling1(Object length, Object first) {
    return 'Instalando (1/$length): $first...';
  }

  @override
  String appsInstallingSplitApks(Object length) {
    return 'Instalando $length Split APKs...';
  }

  @override
  String get appsStartInstall => 'Iniciar instalación';

  @override
  String appsIgnoredNonApkItemS(Object length) {
    return 'Se ignoraron $length elemento(s) que no son APK.';
  }

  @override
  String get appsUsesAdbInstallRD =>
      'Usa `adb install -r -d` para instalar cada APK secuencialmente.';

  @override
  String get appsUsesAdbInstallMultipleR =>
      'Usa `adb install-multiple -r -d` para instalar todas las partes como una sola app.';

  @override
  String appsInstallApkFiles(Object length) {
    return 'Instalar $length archivos APK';
  }

  @override
  String get appsNoInstallableApkFilesFound =>
      'No se encontraron archivos .apk instalables. Suelta archivo(s) .apk o una carpeta con APK.';

  @override
  String get appsAnApkInstallationIsAlready =>
      'Ya hay una instalación de APK en curso. Espera un momento.';

  @override
  String get filesPaneNew => 'NUEVO';

  @override
  String get filesPaneRename => 'Renombrar';

  @override
  String get filesPaneCopyPath => 'Copiar ruta';

  @override
  String get filesPaneDownloadToPc => 'Descargar al PC';

  @override
  String get filesPaneSelect => 'Seleccionar';

  @override
  String get filesPaneDeselect => 'Deseleccionar';

  @override
  String get filesPaneQuickPreview => 'Vista rápida';

  @override
  String get filesPaneViewEdit => 'Ver / Editar';

  @override
  String get filesPanePlayVideo => 'Reproducir video';

  @override
  String get filesPanePathCopied => 'Ruta copiada';

  @override
  String get filesPaneActions => 'Acciones';

  @override
  String get filesPaneDragSelectedItemSTo =>
      'Arrastra los elementos seleccionados al panel opuesto';

  @override
  String get filesPaneDropOnOppositePaneCopy =>
      'Suelta en el panel opuesto (Copiar / Cortar)';

  @override
  String filesPaneItems(Object count) {
    return '$count elementos';
  }

  @override
  String filesPaneDropPcFiles(Object paneName) {
    return 'Suelta archivos del PC → $paneName';
  }

  @override
  String filesPaneDropToUploadFileS(Object totalFiles, Object paneName) {
    return 'Suelta para subir $totalFiles archivo(s) → $paneName';
  }

  @override
  String get filesPaneDropFilesNotFolders => 'Suelta archivos (no carpetas)';

  @override
  String get filesPaneTransferInProgress => 'Transferencia en curso';

  @override
  String get filesPaneRightPane => 'Panel derecho';

  @override
  String get filesPaneLeftPane => 'Panel izquierdo';

  @override
  String get filesPaneHoldShiftToMove => '  ·  Mantén Shift para mover';

  @override
  String filesPaneDropToCopyItemS(Object count, Object paneName) {
    return 'Suelta para COPIAR $count elemento(s) a $paneName';
  }

  @override
  String filesPaneDropToCutMoveItem(Object count, Object paneName) {
    return 'Suelta para CORTAR Y MOVER $count elemento(s) a $paneName';
  }

  @override
  String get filesPaneDoubleClickOpenDragTo =>
      'Doble clic para abrir · Arrastra para seleccionar';

  @override
  String filesPaneFoldersFiles(Object dirs, Object files) {
    return '$dirs carpetas · $files archivos';
  }

  @override
  String get filesPaneClearSelectionEsc => 'Limpiar selección (Esc)';

  @override
  String get filesPaneDeleteSelected => 'Eliminar selección';

  @override
  String get filesPaneDownloadToPc2 => 'Descargar al PC';

  @override
  String get filesPaneMove => 'Mover';

  @override
  String get filesPaneAll => 'Todo';

  @override
  String get filesPaneClear => 'Limpiar';

  @override
  String filesPaneSelected(Object length) {
    return '$length seleccionado(s)';
  }

  @override
  String get filesPaneEmptyFolder => 'Carpeta vacía';

  @override
  String get filesPaneNoMatchingItems => 'No hay elementos coincidentes';

  @override
  String get filesPaneExternal => 'Externo';

  @override
  String get filesPaneDescending => 'Descendente';

  @override
  String get filesPaneAscending => 'Ascendente';

  @override
  String get filesPaneModifiedTime => 'Fecha de modificación';

  @override
  String get filesPaneSize => 'Tamaño';

  @override
  String get filesPaneName => 'Nombre';

  @override
  String get filesPaneSortBy => 'Ordenar por';

  @override
  String get filesPaneToggleHidden => 'Mostrar/ocultar archivos ocultos';

  @override
  String get filesPaneClearSelectionEsc2 => 'Limpiar selección (Esc)';

  @override
  String filesPaneFilter(Object length) {
    return 'Filtrar ($length)...';
  }

  @override
  String get filesPaneRefresh => 'Actualizar';

  @override
  String get filesPaneUploadPcFilesHere => 'Subir archivos del PC aquí';

  @override
  String get filesPaneNewFolder => 'Nueva carpeta';

  @override
  String get filesPaneSyncLeftPaneToThis =>
      'Sincronizar panel izquierdo a esta carpeta';

  @override
  String get filesPaneSyncRightPaneToThis =>
      'Sincronizar panel derecho a esta carpeta';

  @override
  String get filesPaneEditPath => 'Editar ruta';

  @override
  String get filesPaneParentFolder => 'Carpeta superior';

  @override
  String get filesPaneBack => 'Atrás';

  @override
  String get filesPaneRight => 'Derecho';

  @override
  String get filesPaneLeft => 'Izquierdo';

  @override
  String get filesPaneCopyToLeft => 'Copiar a izquierda';

  @override
  String get filesPaneCopyToRight => 'Copiar a derecha';

  @override
  String get filesPaneMoveToLeft => 'Mover a izquierda';

  @override
  String get filesPaneMoveToRight => 'Mover a derecha';

  @override
  String filesPaneDeletedItemS(Object deleted) {
    return 'Se eliminaron $deleted elemento(s)';
  }

  @override
  String filesPaneDeletedError(Object deleted, Object length, Object lastErr) {
    return 'Eliminados $deleted/$length. Error: $lastErr';
  }

  @override
  String get filesPaneDeleteAll => 'Eliminar todo';

  @override
  String filesPanePermanentlyDeleteSelectedItemS(Object length) {
    return '¿Eliminar permanentemente $length elemento(s) seleccionado(s)?';
  }

  @override
  String get filesPaneBatchDelete => 'Eliminación por lotes';

  @override
  String filesPaneDeleted(Object name) {
    return 'Se eliminó $name';
  }

  @override
  String get filesPaneDelete => 'Eliminar';

  @override
  String filesPanePermanentlyDelete(Object fullPath) {
    return '¿Eliminar permanentemente \"$fullPath\"?';
  }

  @override
  String get filesPaneDeleteItem => 'Eliminar elemento';

  @override
  String get filesPaneNewName => 'Nuevo nombre';

  @override
  String get filesPaneFolderName => 'Nombre de carpeta';

  @override
  String filesPaneMoreOpenFolderToBrowse(Object maxItems) {
    return '+$maxItems más (abre la carpeta para explorar)';
  }

  @override
  String get filesPaneNoSubfolders => 'Sin subcarpetas';

  @override
  String filesPaneCannotList(Object parentDir, Object e) {
    return 'No se puede listar $parentDir: $e';
  }

  @override
  String filesPaneAndroidBlocksInternalStorageFor(Object clean) {
    return 'Android bloquea el almacenamiento interno ($clean) para apps de producción en dispositivos sin root.';
  }

  @override
  String get filesPaneLargeFolderYouCanGo =>
      'Carpeta grande. Puedes volver o cambiar en cualquier momento.';

  @override
  String filesPaneOpening(Object name) {
    return 'Abriendo \"$name\"';
  }

  @override
  String get filesPaneReadingFolderContents =>
      'Leyendo contenido de la carpeta...';

  @override
  String filesPaneReadItems(Object loadedCount) {
    return 'Leídos $loadedCount elementos...';
  }

  @override
  String get filesGuidePrevNextPhoto => 'Foto ant. / sig.';

  @override
  String get filesGuideSaveEditToPhone => 'Guardar cambios al teléfono';

  @override
  String get filesGuideVideosStreamIntoALocal =>
      'Los videos se almacenan en caché local mediante ADB sync de alta velocidad y se abren automáticamente en tu reproductor de hardware del sistema.';

  @override
  String get filesGuidePhotosRenderLazyThumbnailsDouble =>
      'Las fotos muestran miniaturas diferidas; haz doble clic para hacer zoom y pasar con ← / → (HEIC/AVIF/SVG pueden abrirse en el visor del sistema).';

  @override
  String get filesGuideDoubleClickJsonXmlYaml =>
      'Haz doble clic en archivos JSON, XML, YAML, Kotlin, Dart, logs o configuración para vista previa con resaltado de sintaxis, números de línea, formato JSON y edición en vivo guardada directo al teléfono.';

  @override
  String get filesGuideVideoCache => 'Caché de video';

  @override
  String get filesGuideGallery => 'Galería ← →';

  @override
  String get filesGuideSyntaxHighlightedCodeEditorRich =>
      'Editor con resaltado de sintaxis y vista previa multimedia';

  @override
  String get filesGuidePreviewEdit => 'Vista y edición';

  @override
  String get filesGuideMove => 'Mover';

  @override
  String get filesGuidePaste => 'Pegar';

  @override
  String get filesGuideCut => 'Cortar';

  @override
  String get filesGuideNewlyUploadedCopiedMovedOr =>
      'Los archivos recién subidos, copiados, movidos o creados se destacan en verde esmeralda con la insignia NUEVO y se desplazan a la vista automáticamente.';

  @override
  String get filesGuideDragFilesFromWindowsMacos =>
      'Arrastra archivos desde el explorador de Windows/macOS/Linux directamente al panel izquierdo o derecho para subirlos a esa carpeta exacta.';

  @override
  String get filesGuideSelectItemsFirstClickOr =>
      'Selecciona primero los elementos (clic o recuadro de selección) y arrástralos al panel opuesto: zona superior para Copiar, franja inferior (o mantén Shift) para Cortar y mover dentro del dispositivo.';

  @override
  String get filesGuideBottomStripCutMove => 'Franja inferior: CORTAR Y MOVER';

  @override
  String get filesGuideUpperZoneCopyHoldShift =>
      'Zona superior: COPIAR\n(Mantén Shift = Mover)';

  @override
  String get filesGuideNewAutoScroll => 'NUEVO · Desplazamiento auto.';

  @override
  String get filesGuideDropPcFilesToLeft =>
      'Suelta archivos del PC\na la izquierda o derecha';

  @override
  String get filesGuideDragBetweenPanesToCopy =>
      'Arrastra entre paneles para Copiar/Cortar, o suelta archivos del PC';

  @override
  String get filesGuideDragDrop => 'Arrastrar y soltar';

  @override
  String get filesGuideClear => 'Limpiar';

  @override
  String get filesGuideDeleteConfirm => 'Eliminar (confirmar)';

  @override
  String get filesGuideRange => 'Rango';

  @override
  String get filesGuideToggle => 'Alternar';

  @override
  String get filesGuideSelectedItemsShowAClean =>
      'Los elementos seleccionados muestran un resaltado limpio y un tirador; el pie de página fijo cambia en el sitio a acciones por lotes sin desplazar ni tapar ninguna fila.';

  @override
  String get filesGuidePressAndDragAnywhereOver =>
      'Mantén pulsado y arrastra sobre filas no seleccionadas o espacio vacío para dibujar un recuadro de selección (sin arrastres accidentales; se desplaza en los bordes).';

  @override
  String get filesGuideMarqueeBox => 'Recuadro de selección';

  @override
  String get filesGuideDesktopNativeMultiSelectMarquee =>
      'Selección múltiple nativa de escritorio y recuadro';

  @override
  String get filesGuideSelect => 'Selección';

  @override
  String get filesGuideBackUp => 'Atrás / Subir';

  @override
  String get filesGuideOpenPreview => 'Abrir / vista previa';

  @override
  String get filesGuideDoubleClick => 'Doble clic';

  @override
  String get filesGuideDragTheLeftRailEdge =>
      'Arrastra el borde del panel lateral izquierdo para expandir/contraer iconos, o el tirador central para redimensionar los paneles.';

  @override
  String get filesGuideClickAnyBreadcrumbSegmentTo =>
      'Haz clic en cualquier segmento de la ruta para subir, o en el separador \">\" contiguo para desplegar carpetas hermanas o subcarpetas.';

  @override
  String get filesGuideUseEachPaneSSync =>
      'Usa el botón Sincronizar de cada panel para replicar su carpeta en el otro, o haz clic en Intercambiar paneles en la barra superior.';

  @override
  String get filesGuideClickEitherPaneToMake =>
      'Haz clic en cualquier panel para activarlo (borde resaltado). Los marcadores de la barra lateral navegan en el panel activo.';

  @override
  String get filesGuideDrag => 'Arrastrar';

  @override
  String get filesGuideLeftActive => 'Izquierdo · Activo';

  @override
  String get filesGuideTwoIndependentAndroidFoldersSide =>
      'Dos carpetas Android independientes lado a lado';

  @override
  String get filesGuideDualPane => 'Doble panel';

  @override
  String get filesGuideNext => 'Siguiente';

  @override
  String get filesGuideGotIt => 'Entendido';

  @override
  String get filesGuidePrevious => 'Anterior';

  @override
  String get filesGuideSkip => 'Omitir';

  @override
  String get filesGuide4QuickTipsToMaster =>
      '4 consejos rápidos para dominar transferencias y edición en doble panel';

  @override
  String get filesGuideFileManagerQuickGuide =>
      'Guía rápida del gestor de archivos';

  @override
  String get filesGuideWelcomeToMtDualPane =>
      'Bienvenido a Archivos MT de doble panel';

  @override
  String filesFoldersFiles(Object activeFolders, Object activeFiles) {
    return '$activeFolders carpetas · $activeFiles archivos';
  }

  @override
  String get filesActiveRight => 'Activo · Derecho';

  @override
  String get filesActiveLeft => 'Activo · Izquierdo';

  @override
  String get filesDeveloper => 'DESARROLLADOR';

  @override
  String get filesStorage => 'ALMACENAMIENTO';

  @override
  String get filesCollapseToIconRailOr =>
      'Contraer a barra de iconos (o arrastra el borde)';

  @override
  String get filesExpandSidebarOrDragEdge =>
      'Expandir barra lateral (o arrastra el borde)';

  @override
  String get filesPlaces => 'LUGARES';

  @override
  String get filesQuickGuideShortcuts => 'Guía rápida y atajos';

  @override
  String get filesSwapPanes => 'Intercambiar paneles';

  @override
  String get filesClearClipboard => 'Limpiar portapapeles';

  @override
  String get filesMtDualPaneExplorerCopy =>
      'Explorador MT de doble panel · Copia y mueve directo en el dispositivo';

  @override
  String get filesStorage2 => 'Almacenamiento';

  @override
  String filesDeviceIsNotReady(Object label) {
    return 'El dispositivo no está listo ($label).';
  }

  @override
  String filesCopyingItemS(Object length, Object dstDir) {
    return 'Copiando $length elemento(s) → $dstDir';
  }

  @override
  String filesMovingItemS(Object length, Object dstDir) {
    return 'Moviendo $length elemento(s) → $dstDir';
  }

  @override
  String filesSourceAndDestinationFoldersAre(Object dstDir) {
    return 'Las carpetas de origen y destino son la misma ($dstDir).';
  }

  @override
  String filesDownloadFailed(Object e) {
    return 'Error al descargar: $e';
  }

  @override
  String get filesDownloadCancelled => 'Descarga cancelada';

  @override
  String filesDownloadedFileSTo(Object done, Object targetDir) {
    return 'Se descargaron $done archivo(s) en $targetDir';
  }

  @override
  String filesDownloading(Object name) {
    return 'Descargando $name';
  }

  @override
  String filesDownloading2(Object v0, Object length, Object name) {
    return 'Descargando ($v0/$length) $name';
  }

  @override
  String get filesPleaseSelectAtLeastOne =>
      'Selecciona al menos un archivo (la descarga de carpetas aún no es compatible).';

  @override
  String filesDownloaded(Object name, Object bytes) {
    return 'Descargado $name ($bytes)';
  }

  @override
  String filesUploadFailed(Object e) {
    return 'Error al subir: $e';
  }

  @override
  String get filesUploadCancelled => 'Subida cancelada';

  @override
  String filesUploadedFileSTo(
    Object length,
    Object targetDir,
    Object skippedNote,
  ) {
    return 'Se subieron $length archivo(s) a $targetDir$skippedNote';
  }

  @override
  String filesSkippedFolderS(Object skippedDirs) {
    return ' (se omitieron $skippedDirs carpeta(s))';
  }

  @override
  String filesUploading(Object name, Object targetDir) {
    return 'Subiendo $name → $targetDir';
  }

  @override
  String filesUploading2(
    Object v0,
    Object length,
    Object name,
    Object targetDir,
  ) {
    return 'Subiendo ($v0/$length) $name → $targetDir';
  }

  @override
  String filesCopiedItemSFocusDestination(Object length, Object mod) {
    return 'Se copiaron $length elemento(s). Enfoca el panel destino y pulsa $mod+V.';
  }

  @override
  String filesCutItemSFocusDestination(Object length, Object mod) {
    return 'Se cortaron $length elemento(s). Enfoca el panel destino y pulsa $mod+V.';
  }

  @override
  String get filesFolderUploadIsNotSupported =>
      'La subida directa de carpetas aún no es compatible. Suelta archivos.';

  @override
  String get filesAFileOperationIsAlready =>
      'Ya hay una operación de archivos en curso. Espera un momento.';

  @override
  String get filesPreviewSaveAs => 'Guardar como...';

  @override
  String get filesPreviewShowCache => 'Mostrar caché';

  @override
  String get filesPreviewPlayAgain => 'Reproducir de nuevo';

  @override
  String get filesPreviewCachedLocallySoReopeningThis =>
      'En caché local para que volver a abrir este video sea instantáneo.';

  @override
  String get filesPreviewOpenedInYourSystemVideo =>
      'Abierto en tu reproductor de video del sistema';

  @override
  String get filesPreviewCachingVideoForPlayback =>
      'Almacenando video en caché para reproducción...';

  @override
  String get filesPreviewOpenWithSystemViewer =>
      'Abrir con el visor del sistema';

  @override
  String filesPreviewBuiltInRendererDoesNot(Object ext) {
    return 'El renderizador integrado no decodifica $ext directamente. Ábrelo sin problemas con el visor de imágenes de tu sistema.';
  }

  @override
  String filesPreviewImageCachedLocally(Object ext) {
    return 'Imagen $ext en caché local';
  }

  @override
  String get filesPreviewDownload => 'Descargar';

  @override
  String get filesPreviewOpenInSystemApp => 'Abrir en app del sistema';

  @override
  String get filesPreviewNext => 'Siguiente (→)';

  @override
  String get filesPreviewPrevious => 'Anterior (←)';

  @override
  String filesPreviewLoadingImage(Object rxBytes, Object totalBytes) {
    return 'Cargando imagen ($rxBytes / $totalBytes)...';
  }

  @override
  String get filesPreviewSaveCtrlS => 'Guardar (Ctrl+S)';

  @override
  String get filesPreviewContentCopied => 'Contenido copiado';

  @override
  String get filesPreviewRevert => 'Revertir';

  @override
  String get filesPreviewFormatJson => 'Formatear JSON';

  @override
  String get filesPreviewLargeFile260KbSyntax =>
      'Archivo grande (>260 KB): resaltado de sintaxis pausado para mantener 60 FPS al desplazarse y editar.';

  @override
  String get filesPreviewBinaryBytesDetectedEditingIs =>
      'Se detectaron bytes binarios — la edición está desactivada para evitar dañar el archivo.';

  @override
  String get filesPreviewView => 'Vista';

  @override
  String get filesPreviewEnableWordWrap => 'Activar ajuste de línea';

  @override
  String get filesPreviewDisableWordWrap => 'Desactivar ajuste de línea';

  @override
  String get filesPreviewSyntaxHighlighting => 'Resaltado de sintaxis';

  @override
  String get filesPreviewLines => 'líneas';

  @override
  String get filesPreviewModified => 'Modificado';

  @override
  String get filesPreviewDiscard => 'Descartar';

  @override
  String filesPreviewDiscardYourEditsTo(Object name) {
    return '¿Descartar tus cambios en \"$name\"?';
  }

  @override
  String get filesPreviewUnsavedChanges => 'Cambios sin guardar';

  @override
  String filesPreviewInvalidJson(Object e) {
    return 'JSON no válido: $e';
  }

  @override
  String filesPreviewSaveFailed(Object e) {
    return 'Error al guardar: $e';
  }

  @override
  String filesPreviewSavedToDevice(Object name) {
    return 'Se guardó $name en el dispositivo';
  }

  @override
  String get logcatJumpToBottom => 'Ir al final';

  @override
  String logcatLatest(Object unseenWhileScrolledUp) {
    return 'Últimos (+$unseenWhileScrolledUp)';
  }

  @override
  String get logcatFullLogLineCopied => 'Línea completa de registro copiada';

  @override
  String get logcatWaitingForLogcatOutput => 'Esperando salida de Logcat...';

  @override
  String get logcatInvalidRegularExpression => 'Expresión regular no válida';

  @override
  String get logcatExportLog => 'Exportar .log';

  @override
  String get logcatClearDeviceLogcatLogcatC =>
      'Limpiar Logcat del dispositivo (logcat -c)';

  @override
  String get logcatClearView => 'Limpiar vista';

  @override
  String get logcatAutoScroll => 'Despl. automático';

  @override
  String get logcatWrap => 'Ajuste de línea';

  @override
  String get logcatPause => 'Pausar';

  @override
  String get logcatResume => 'Reanudar';

  @override
  String get logcatReconnect => 'Reconectar';

  @override
  String logcatLimit(Object maxCapacity) {
    return 'Límite $maxCapacity';
  }

  @override
  String logcatLines(Object cap, Object cap1) {
    return '$cap líneas ($cap1)';
  }

  @override
  String get logcatAdjustLogcatBufferLineLimit =>
      'Ajustar límite de líneas del búfer Logcat';

  @override
  String get logcatUseRegex => 'Usar Regex';

  @override
  String get logcatInvalidRegularExpression2 => 'Expresión regular no válida';

  @override
  String get logcatFilterByTagOrMessage => 'Filtrar por etiqueta o mensaje...';

  @override
  String get logcatRegexFilter => 'Filtro Regex...';

  @override
  String logcatDeviceIsNotReady(Object label) {
    return 'El dispositivo no está listo ($label).';
  }

  @override
  String get logcatNoLogEntriesToExport => 'No hay registros para exportar';

  @override
  String get logcatClearedDeviceLogcatBuffer =>
      'Búfer Logcat del dispositivo limpiado';

  @override
  String get logcatLockForegroundApp => 'Fijar app en primer plano';

  @override
  String get logcatClearAppFilter => 'Limpiar filtro de app';

  @override
  String get logcatAllAppsPickByName => 'Todas las apps (elegir por nombre)...';

  @override
  String get logcatClickToSelectAnApp =>
      'Haz clic para seleccionar una app por nombre o paquete';

  @override
  String get logcatOffline => ' · inactiva';

  @override
  String logcatTrackingPackage(Object pkg) {
    return 'Siguiendo paquete: $pkg';
  }

  @override
  String logcatTracking(Object shownName, Object pkg) {
    return 'Siguiendo: $shownName ($pkg)';
  }

  @override
  String get logcatNoForegroundAppDetected =>
      'No se detectó ninguna app en primer plano';

  @override
  String get logcatCopyAll => 'Copiar todo';

  @override
  String logcatCopiedLines(Object length) {
    return 'Se copiaron $length líneas';
  }

  @override
  String logcatLogContextLinesFreeMulti(Object length) {
    return 'Contexto del registro ($length líneas · Selección libre multilínea)';
  }

  @override
  String get logcatInspectContext40Lines =>
      'Inspeccionar contexto (±40 líneas)';

  @override
  String logcatFilterByTag(Object tag) {
    return 'Filtrar por etiqueta \"$tag\"';
  }

  @override
  String get logcatCopyFullLine => 'Copiar línea completa';

  @override
  String get logcatCopySelectionCtrlC => 'Copiar selección (Ctrl+C)';

  @override
  String get logcatSelectionCopied => 'Selección copiada';

  @override
  String logcatCopiedSelectedLines(Object lineCount) {
    return 'Se copiaron $lineCount líneas seleccionadas';
  }

  @override
  String get logcatPickerSys => 'SIS';

  @override
  String get logcatPickerFg => 'ACT';

  @override
  String logcatPickerIndexingAppNames(Object hydrateDone, Object hydrateTotal) {
    return 'Indexando nombres de apps ($hydrateDone/$hydrateTotal)...';
  }

  @override
  String logcatPickerTrackCustomPackageProcess(Object query) {
    return 'Seguir paquete/proceso personalizado: \"$query\"';
  }

  @override
  String logcatPickerTrackDirectly(Object query) {
    return 'Seguir \"$query\" directamente';
  }

  @override
  String get logcatPickerSearchAllApps => 'Buscar en todas las apps';

  @override
  String get logcatPickerNoMatchingApps => 'No hay apps coincidentes';

  @override
  String logcatPickerNoMatchInCurrentTab(Object allCount) {
    return 'Sin coincidencias en esta pestaña. ¿Probar \"Todas ($allCount)\"?';
  }

  @override
  String get logcatPickerLoadingInstalledApps =>
      'Cargando aplicaciones instaladas...';

  @override
  String get logcatPickerForeground => 'Primer plano:';

  @override
  String get logcatPickerAllApps => 'Todas las apps';

  @override
  String logcatPickerAll(Object allCount) {
    return 'Todas ($allCount)';
  }

  @override
  String logcatPickerRunning(Object runningCount) {
    return 'En ejecución ($runningCount)';
  }

  @override
  String logcatPickerUser(Object userCount) {
    return 'Usuario ($userCount)';
  }

  @override
  String get logcatPickerSearchAppNameOrPackage =>
      'Buscar nombre o paquete (Enter para elegir)...';

  @override
  String get logcatPickerRefreshAppList => 'Actualizar lista de apps';

  @override
  String get logcatPickerSearchByAppDisplayName =>
      'Busca por nombre visible o paquete · las apps en ejecución aparecen primero';

  @override
  String get logcatPickerFilterLogcatByApp => 'Filtrar Logcat por aplicación';

  @override
  String get mirrorGuideChangesToMouseMappingApply =>
      'Los cambios en la asignación del ratón se aplican en la próxima sesión.';

  @override
  String get mirrorGuideChineseCjkTypingTipUhid =>
      'Consejo de escritura CJK: el modo Teclado físico UHID está activo por defecto. En Windows, al enfocar la ventana de duplicación el IME del sistema cambia a inglés para evitar capturas de teclas — escribe directo con el IME del teléfono (pulsa Alt+K para configurar la distribución). ¿Necesitas el teclado en pantalla para probar diseños adjustResize / imePadding? Activa \"Forzar teclado virtual\" en vivo en el panel de Duplicación sin reiniciar.';

  @override
  String get mirrorGuideClickTheMoonButtonOr =>
      'Pulsa el botón de luna o Alt+O para apagar solo la retroiluminación del teléfono manteniendo activa la duplicación.';

  @override
  String get mirrorGuideScreenOffMirroring =>
      'Duplicación con pantalla apagada';

  @override
  String get mirrorGuidePushWindowToScreenTop =>
      'Empuja la ventana al borde superior de la pantalla para ocultarla; toca el borde superior para desplegarla.';

  @override
  String get mirrorGuideTopEdgeAutoHide => 'Autoocultar en borde superior';

  @override
  String get mirrorGuideGamePassthrough => 'Paso directo (Juegos)';

  @override
  String get mirrorGuide3ButtonMRecents => '3 botones (C=Recientes)';

  @override
  String get mirrorGuideStandard => 'Estándar';

  @override
  String get mirrorGuideNativeScrcpyMouseKeyboardShortcuts =>
      'Atajos nativos de ratón y teclado de scrcpy sin latencia';

  @override
  String get mirrorGuidePhysicalKeyboardSettings => 'Ajustes de teclado físico';

  @override
  String get mirrorGuideRecentsAppSwitch => 'Recientes / Cambiar app';

  @override
  String get mirrorPanel30sBuffer => 'Búfer 30 s';

  @override
  String get mirrorPanelKeepALowOverhead30s =>
      'Mantiene un búfer circular de video de 30 s de bajo consumo para guardar retroactivamente fallos esporádicos';

  @override
  String get mirrorPanelStop30sTimeMachineRolling =>
      'Detener búfer circular de 30 s de la Máquina del tiempo';

  @override
  String mirrorPanelSave30sS(Object secs) {
    return 'Guardar 30 s (${secs}s)';
  }

  @override
  String get mirrorPanelSaving30s => 'Guardando 30 s...';

  @override
  String get mirrorPanelSaveTheLast30sRolling =>
      'Guardar el clip de los últimos ~30 s + Logcat sincronizado';

  @override
  String mirrorPanelOpenedPhysicalKeyboardSettingsOn(Object displayName) {
    return 'Se abrieron los ajustes de Teclado físico en $displayName.';
  }

  @override
  String get mirrorPanelPhoneKeyboardSettings =>
      'Ajustes de teclado del teléfono';

  @override
  String get mirrorPanelPhoneKeyboardSettings2 =>
      'Ajustes de teclado del teléfono';

  @override
  String get mirrorPanelOpenAndroidPhysicalKeyboardSettings =>
      'Abre los ajustes de Teclado físico de Android para configurar el IME del teléfono en escritura UHID (o pulsa Alt+K en la ventana).';

  @override
  String get mirrorPanelForceSoftKeyboard => 'Forzar teclado virtual';

  @override
  String get mirrorPanelForceAndroidToShowThe =>
      'Fuerza a Android a mostrar el teclado virtual completo en pantalla (conservando su altura real para pruebas de diseño adjustResize / imePadding). Se restaura automáticamente al desconectar.';

  @override
  String get mirrorPanelPreferTextInput => 'Priorizar entrada de texto';

  @override
  String get mirrorPanelAoaHardwareUsb => 'Hardware AOA (USB)';

  @override
  String get mirrorPanelSdkInjectCompat => 'Inyección SDK (Compat.)';

  @override
  String get mirrorPanelUhidPhysicalRecommended => 'UHID físico (Recomendado)';

  @override
  String get mirrorPanelKeyboardInput => 'Entrada de teclado';

  @override
  String mirrorPanelSavedSClipLogcat(
    Object estimatedDurationSeconds,
    Object outputDir,
  ) {
    return 'Guardado clip de ~${estimatedDurationSeconds}s + Logcat: $outputDir';
  }

  @override
  String get mirrorPanelSaveLast30s => 'Guardar últimos 30 s';

  @override
  String get mirrorPanel30sTimeMachineRollingBuffer =>
      'Búfer circular de 30 s iniciado (segmentos continuos de 15 s)';

  @override
  String get mirrorPanelStopped30sRollingBufferAnd =>
      'Búfer circular de 30 s detenido y clips temporales limpiados';

  @override
  String get mirrorPanel30sTimeMachineBuffer => 'Búfer Máquina del tiempo 30 s';

  @override
  String get mirrorPanelSoftKeyboardToggle => 'Alternar teclado virtual';

  @override
  String get mirrorPanelOnScreenSoftKeyboardHidden =>
      'Teclado virtual en pantalla oculto mientras el teclado UHID/AOA está activo (aplicado en vivo).';

  @override
  String get mirrorPanelOnScreenSoftKeyboardForced =>
      'Teclado virtual forzado en pantalla (altura completa conservada para pruebas de diseño, aplicado en vivo).';

  @override
  String get bridgeDialogUninstallPlugin => 'Desinstalar plugin';

  @override
  String get bridgeDialogOpenPluginsFolder => 'Abrir carpeta de plugins';

  @override
  String get bridgeDialogRunning => 'En ejecución';

  @override
  String bridgeDialogInstalledV(Object installedVersion) {
    return 'Instalado v$installedVersion';
  }

  @override
  String get bridgeDialogDisabledInIde => 'Desactivado en el IDE';

  @override
  String get bridgeDialogAfterRestartingAndroidStudioThis =>
      'Tras reiniciar Android Studio, este diálogo y la insignia inferior de AS se activarán automáticamente en unos 3 segundos.';

  @override
  String get bridgeDialogConnectedSwitchBetweenMultipleAndroid =>
      '¡Conectado! Cambia entre múltiples ventanas de Android Studio en cualquier momento.';

  @override
  String get bridgeDialogRestartAndroidStudioToAuto =>
      'Reinicia Android Studio para conectar automáticamente';

  @override
  String get bridgeDialogSelectAll => 'Seleccionar todo';

  @override
  String get bridgeDialogDeselectAll => 'Deseleccionar todo';

  @override
  String bridgeDialogOneClickInstallToAndroid(Object length) {
    return 'Instalar en 1 clic en Android Studio ($length)';
  }

  @override
  String bridgeDialogReinstallRepair(Object length) {
    return 'Reinstalar / Reparar ($length)';
  }

  @override
  String get bridgeDialogExtractsFscrcpyAndroidStudioCompanion =>
      'Extrae fscrcpy-android-studio-companion directamente en la carpeta de plugins seleccionada.';

  @override
  String get bridgeDialogOneClickInstall => 'Instalación en 1 clic';

  @override
  String get bridgeDialogNoStandardAndroidStudioConfig =>
      'No se detectó automáticamente una carpeta de configuración estándar de Android Studio. Haz clic en \"Exportar ZIP del plugin\" abajo y luego ve en Android Studio a Settings -> Plugins -> icono de engranaje -> Install Plugin from Disk...';

  @override
  String get bridgeDialogSelectTargetIdeVersionS =>
      'Selecciona la(s) versión(es) del IDE destino para instalar sin conexión el plugin integrado de 87 KB.';

  @override
  String get bridgeDialogDetectedLocalAndroidStudio =>
      'Android Studio local detectado';

  @override
  String get bridgeDialogAttachDebugger => 'Adjuntar depurador';

  @override
  String get bridgeDialogPsiJumpToSource => 'Salto PSI al código';

  @override
  String get bridgeDialogGutterActivityDeeplink =>
      'Activity/DeepLink en margen';

  @override
  String get bridgeDialog1ClickMirror => 'Duplicar en 1 clic';

  @override
  String bridgeDialogAlignedWithAndroidStudioAdb(Object studioAdb) {
    return 'Alineado con ADB de Android Studio: $studioAdb';
  }

  @override
  String bridgeDialogOpenProjects(Object length) {
    return 'Proyectos abiertos ($length)';
  }

  @override
  String get bridgeDialogExportPluginZip => 'Exportar ZIP del plugin';

  @override
  String get bridgeDialogPluginInstallationMultiIdeManagement =>
      'Instalación de plugins y gestión multi-IDE';

  @override
  String get bridgeDialogRescanAndroidStudio =>
      'Volver a detectar Android Studio';

  @override
  String bridgeDialogConnectedToWs1270(
    Object ideName,
    Object ideVersion,
    Object port,
  ) {
    return 'Conectado a $ideName $ideVersion · ws://127.0.0.1:$port';
  }

  @override
  String get bridgeDialogAndroidStudioCompanion =>
      'Complemento de Android Studio';

  @override
  String bridgeDialogExportFailed(Object e) {
    return 'Error al exportar: $e';
  }

  @override
  String bridgeDialogExportedPluginZipToIn(Object path) {
    return 'ZIP del plugin exportado a $path. En Android Studio: Settings -> Plugins -> icono de engranaje -> Install Plugin from Disk...';
  }

  @override
  String bridgeDialogCannotUninstallWhileIsRunning(Object displayName) {
    return 'No se puede desinstalar mientras $displayName esté abierto bloqueando el JAR. Ciérralo primero e inténtalo de nuevo.';
  }

  @override
  String bridgeDialogRemovedPluginFromRestartAndroid(Object displayName) {
    return 'Plugin eliminado de $displayName. Reinicia Android Studio para aplicar los cambios.';
  }

  @override
  String bridgeDialogOneClickInstallFailed(Object e) {
    return 'Error en la instalación en 1 clic: $e';
  }

  @override
  String get bridgeDialogCouldNotOverwritePluginWhile =>
      'No se pudo sobrescribir el plugin mientras Android Studio bloquea el JAR anterior. Cierra Android Studio y reintenta, o haz clic en \"Exportar ZIP del plugin\".';

  @override
  String get diagUnauthorizedTitle =>
      'Depuración USB no autorizada en el dispositivo';

  @override
  String get diagUnauthorizedSuggestion =>
      'Toca \"Permitir depuración USB\" en la pantalla del teléfono y reintenta la duplicación.';

  @override
  String get diagDeviceNotFoundTitle => 'Dispositivo ADB destino no encontrado';

  @override
  String get diagDeviceNotFoundSuggestion =>
      'El dispositivo pudo haberse desconectado. Verifica el cable USB o la conexión inalámbrica.';

  @override
  String get diagCodecUnsupportedTitle =>
      'El codificador de video del dispositivo no admite estos ajustes';

  @override
  String get diagCodecUnsupportedSuggestion =>
      'Algunos dispositivos no admiten H.265/AV1 ni resoluciones altas. Prueba cambiar a H.264 con un tamaño máximo menor.';

  @override
  String get diagAudioFailedTitle => 'Error al inicializar el reenvío de audio';

  @override
  String get diagAudioFailedSuggestion =>
      'Android 10 o inferior y algunas ROM no admiten reenvío nativo de audio. Desactiva el audio y reintenta.';

  @override
  String get diagReverseFailedTitle => 'Error en el túnel inverso ADB';

  @override
  String get diagReverseFailedSuggestion =>
      'Hubo un conflicto de puerto local o el dispositivo no admite adb reverse. Activa --force-adb-forward y reintenta.';

  @override
  String get diagKeyboardInitFailedTitle =>
      'Error al inicializar la emulación de teclado físico';

  @override
  String get diagKeyboardInitFailedSuggestion =>
      'El kernel del dispositivo no admite UHID o el modo inalámbrico no admite teclado AOA. Cambia a inyección SDK y reintenta.';

  @override
  String get accentCobalt => 'Azul cobalto';

  @override
  String get accentEmerald => 'Esmeralda';

  @override
  String get accentIndigo => 'Índigo';

  @override
  String get accentCyan => 'Cian';

  @override
  String get accentAmber => 'Ámbar';

  @override
  String get accentRose => 'Rosa';

  @override
  String get accentSlate => 'Pizarra';

  @override
  String wirelessFoundPairingService(String address) {
    return 'Servicio de emparejamiento encontrado en $address, emparejando...';
  }

  @override
  String get wirelessPairedWaitingConnect =>
      '¡Emparejado! Esperando puerto de conexión de depuración inalámbrica...';

  @override
  String wirelessPairingFailed(String detail) {
    return 'Error de emparejamiento: $detail';
  }

  @override
  String wirelessConnectedTarget(String target) {
    return 'Conectado: $target';
  }

  @override
  String get wirelessEnterIpPort =>
      'Ingresa IP:Port del dispositivo (ej. 192.168.1.25:5555)';

  @override
  String get wirelessConnectionRequestSent => 'Solicitud de conexión enviada';

  @override
  String get wirelessEnterPairIpAndCode =>
      'Ingresa IP:Port de emparejamiento y el código de 6 dígitos';

  @override
  String get wirelessPairFailedVerify =>
      'Error de emparejamiento. Verifica que el código y el puerto sigan vigentes.';

  @override
  String wirelessPairedAndConnected(String detail) {
    return 'Emparejado y conectado: $detail';
  }

  @override
  String get wirelessPairedManualConnectHint =>
      '¡Emparejado! Si el dispositivo no aparece automáticamente, conéctalo desde la pestaña IP directa.';

  @override
  String get mirrorToastDropBusy =>
      'Ya hay una transferencia o instalación de APK en curso...';

  @override
  String get mirrorToastDropEmpty =>
      'No se encontraron APK instalables ni archivos transferibles';

  @override
  String mirrorToastSendingInit(String label) {
    return 'Enviando $label (0%)...';
  }

  @override
  String mirrorToastSendingProgress(String label, int pct, String speedEta) {
    return 'Enviando $label · $pct%$speedEta';
  }

  @override
  String mirrorToastVerifyingInstall(String label) {
    return 'Verificando e instalando $label (confirma en el teléfono si se solicita)...';
  }

  @override
  String mirrorToastStreamingInit(String label) {
    return 'Transmitiendo $label (0%)...';
  }

  @override
  String mirrorToastStreamingProgress(String label, int pct, String speedEta) {
    return 'Transmitiendo $label · $pct%$speedEta';
  }

  @override
  String mirrorToastSplitApks(int count) {
    return '$count Split APKs';
  }

  @override
  String mirrorToastInstalledApks(int count) {
    return 'Se instalaron $count APK';
  }

  @override
  String mirrorToastSentFiles(int count) {
    return 'Se enviaron $count archivo(s) -> /sdcard/Download';
  }

  @override
  String mirrorToastFailedItems(int count, String firstError) {
    return '$count con error ($firstError)';
  }

  @override
  String get mirrorToastDone => '✓ Listo';

  @override
  String mirrorToastEta(String eta) {
    return 'ETA $eta';
  }

  @override
  String mirrorToastInstallingApk(String name) {
    return 'Instalando $name...';
  }

  @override
  String get mirrorToastApkInstalled => '✓ APK instalado correctamente';

  @override
  String mirrorToastSendingFile(String name) {
    return 'Enviando $name...';
  }

  @override
  String get mirrorToastFilePushed => '✓ Archivo enviado al dispositivo';

  @override
  String mirrorToastTransferFailed(String detail) {
    return '✕ Error de transferencia/instalación: $detail';
  }

  @override
  String recordToastSaved(String fileName) {
    return 'Grabación guardada: $fileName';
  }

  @override
  String recordToastFailed(String error) {
    return 'Error al grabar: $error';
  }

  @override
  String get recordErrTooShort =>
      'Grabación demasiado corta; aún no se capturaron fotogramas.';

  @override
  String recordErrAbnormalExit(int exitCode) {
    return 'La grabación de scrcpy finalizó de forma anormal (exitCode=$exitCode)';
  }

  @override
  String timeMachineToastSaved(String packageName) {
    return 'Instantánea de fallo guardada: $packageName';
  }

  @override
  String shellJumpedInAs(String project) {
    return 'Ubicado en Android Studio ($project)';
  }

  @override
  String get shellJumpedInAsSimple => 'Ubicado en Android Studio';

  @override
  String shellNewVersionAvailable(String version) {
    return 'fScrcpy v$version disponible (actualización sin instalador).';
  }

  @override
  String shellNewVersionBetaAvailable(String version) {
    return 'fScrcpy v$version (Beta) disponible (actualización sin instalador).';
  }

  @override
  String shellDropInstallOrSendTo(String deviceName) {
    return 'Suelta para instalar APK o enviar archivos a $deviceName';
  }

  @override
  String get appsBatchInstallRecommended => 'Por lotes (Recomendado)';

  @override
  String get appsBatchInstallIndependent => 'Por lotes (Independientes)';

  @override
  String get appsSplitApksRecommended => 'Split APKs (Recomendado)';

  @override
  String get appsSplitApksSingleApp => 'Split APKs (Una sola app)';

  @override
  String appsSkippedProtectedPermissions(String permissions) {
    return 'Permisos protegidos del sistema omitidos: $permissions';
  }

  @override
  String bridgeInstalledSuccess(String version, String names) {
    return 'Se instaló v$version en $names. ¡Reinicia Android Studio para activar la conexión automática!';
  }

  @override
  String bridgeInstalledSuccessReEnabled(String version, String names) {
    return 'Se instaló v$version en $names y se volvió a habilitar desde disabled_plugins.txt. ¡Reinicia Android Studio para activar la conexión automática!';
  }

  @override
  String bridgeInstalledPartialLocked(int okCount, int totalCount) {
    return 'Instalado en $okCount/$totalCount IDE(s). Cierra Android Studio si está abierto para actualizar los JAR bloqueados o exporta el ZIP.';
  }

  @override
  String bridgeInstalledPartialError(
    int okCount,
    int totalCount,
    String error,
  ) {
    return 'Instalado en $okCount/$totalCount IDE(s). $error';
  }

  @override
  String bridgeLocalReady(String port) {
    return 'Puente local listo (127.0.0.1:$port)';
  }

  @override
  String bridgeLocalReadyWithBundled(String port, String version) {
    return 'Puente local listo (127.0.0.1:$port) · Plugin integrado v$version';
  }

  @override
  String bridgeAlignAsAdb(String name) {
    return 'Alinear con ADB de AS ($name)';
  }

  @override
  String bridgeUpdateAvailableOld(String version) {
    return 'Actualización disponible ($version)';
  }

  @override
  String get bridgeOldVersionFallback => 'antigua';

  @override
  String filesPaneSelectAllShortcut(String shortcut) {
    return 'Seleccionar todo ($shortcut)';
  }

  @override
  String filesPaneDropCutMoveTo(int count, String paneName) {
    return 'Suelta aquí para CORTAR Y MOVER $count elemento(s) a $paneName';
  }

  @override
  String get filesBookmarkStorage => 'Almacenamiento';

  @override
  String get filesBookmarkDownload => 'Descargas';

  @override
  String get filesBookmarkDcim => 'DCIM';

  @override
  String get filesBookmarkPictures => 'Imágenes';

  @override
  String get filesBookmarkDocuments => 'Documentos';

  @override
  String get filesBookmarkAppData => 'Datos de apps';

  @override
  String get filesBookmarkLocalTmp => 'Tmp local';

  @override
  String filesCannotMoveIntoSelf(String name) {
    return 'No se puede mover \"$name\" dentro de sí misma.';
  }

  @override
  String filesCannotCopyIntoSelf(String name) {
    return 'No se puede copiar \"$name\" dentro de sí misma.';
  }

  @override
  String filesMovedPartial(int okCount, int totalCount, String error) {
    return 'Movidos $okCount/$totalCount. Error: $error';
  }

  @override
  String filesCopiedPartial(int okCount, int totalCount, String error) {
    return 'Copiados $okCount/$totalCount. Error: $error';
  }

  @override
  String filesMovedItemsTo(int count, String dstDir) {
    return 'Se movieron $count elemento(s) a $dstDir';
  }

  @override
  String filesCopiedItemsTo(int count, String dstDir) {
    return 'Se copiaron $count elemento(s) a $dstDir';
  }

  @override
  String filesPasteMoveToLeft(int count) {
    return 'Mover $count → I';
  }

  @override
  String filesPasteMoveToRight(int count) {
    return 'Mover $count → D';
  }

  @override
  String filesPasteCopyToLeft(int count) {
    return 'Pegar $count → I';
  }

  @override
  String filesPasteCopyToRight(int count) {
    return 'Pegar $count → D';
  }

  @override
  String filesActiveLeftSummary(int folders, int files) {
    return 'Activo (Izquierdo): $folders carpetas · $files archivos';
  }

  @override
  String filesActiveRightSummary(int folders, int files) {
    return 'Activo (Derecho): $folders carpetas · $files archivos';
  }

  @override
  String filesGuideShortcutsFullMac(String mod) {
    return 'Admite $mod+Clic para alternar, Shift+Clic para rango, $mod+A seleccionar todo, Delete (o Cmd+Backspace) con confirmación y Esc para limpiar.';
  }

  @override
  String filesGuideShortcutsFull(String mod) {
    return 'Admite $mod+Clic para alternar, Shift+Clic para rango, $mod+A seleccionar todo, Delete (con confirmación) y Esc para limpiar.';
  }

  @override
  String logcatExportedLines(String count) {
    return 'Se exportaron $count líneas de registro';
  }

  @override
  String get logcatOpenContextTooltip => 'Abrir contexto (±40 líneas)';

  @override
  String logcatFilterByTagTooltip(String tag) {
    return 'Filtrar por etiqueta \"$tag\"';
  }

  @override
  String get logcatCopyFullLineTooltip => 'Copiar línea completa';

  @override
  String settingsNewVersionAvailable(String version) {
    return 'Nueva versión disponible: v$version';
  }

  @override
  String settingsNewVersionPrerelease(String version) {
    return 'Nueva versión disponible: v$version (Preliminar)';
  }

  @override
  String get settingsMouseStandard => 'Estándar';

  @override
  String get settingsMouseThreeButton => '3 botones (C=Recientes)';

  @override
  String get settingsMouseGamePassthrough => 'Paso directo (Juegos)';

  @override
  String get settingsShortcutsKeyboardDesc =>
      'Atajos integrados de scrcpy activos siempre que la ventana de duplicación tenga el foco.';

  @override
  String toolsOpenedInAs(String project) {
    return 'Abierto en Android Studio ($project)';
  }

  @override
  String get toolsOpenedInAsSimple => 'Abierto en Android Studio';

  @override
  String get toolsProbeTopActivity => 'Activity superior';

  @override
  String get toolsProbeDisplayDpi => 'Pantalla y DPI';

  @override
  String get toolsProbeWlanIp => 'IP WLAN';

  @override
  String get toolsProbeBatteryInfo => 'Info de batería';

  @override
  String get toolsSampleTestPhone => 'Teléfono de prueba';

  @override
  String get toolsSampleOtpCode => 'Código OTP';

  @override
  String get toolsSampleChineseText => 'Texto chino de ejemplo';

  @override
  String toolsSnippetAccountLabel(String name) {
    return '$name · Cuenta';
  }

  @override
  String toolsSnippetPasswordLabel(String name) {
    return '$name · Contraseña';
  }

  @override
  String get mirrorToastScreenshotSavedCopied => 'Captura guardada y copiada';

  @override
  String get mirrorToastScreenshotSaved => 'Captura guardada';

  @override
  String get mirrorToastRecordingStarted => 'Grabación iniciada...';

  @override
  String get mirrorToastScreenOff =>
      'Pantalla apagada (Alt+Shift+O para encender)';

  @override
  String get mirrorToastScreenOn => 'Pantalla del teléfono encendida';

  @override
  String mirrorToastActionFailed(String error) {
    return 'Error en la acción: $error';
  }

  @override
  String get iosNavTitle => 'iOS / iPadOS';

  @override
  String get iosNavSubtitleDefault => 'AirPlay 2 + Control WDA';

  @override
  String get iosNavSubtitleMirroring => 'AirPlay en vivo';

  @override
  String get iosNavSubtitleListening => 'AirPlay esperando...';

  @override
  String get iosNavSubtitleControlled => 'Control WDA conectado';

  @override
  String get iosWorkspaceTitle => 'Duplicación y control iOS / iPadOS';

  @override
  String get iosWorkspaceSubtitle =>
      'Desacoplado de Android: pantalla inalámbrica AirPlay 2 + control táctil y de teclado WebDriverAgent (WDA).';

  @override
  String get iosRefreshEnv => 'Actualizar entorno';

  @override
  String get iosAirPlayCardTitle => 'Duplicación inalámbrica AirPlay 2';

  @override
  String get iosAirPlayCardDesc =>
      'Sin cables ni firmas: duplicación a 60fps y audio para iPhone y iPad mediante UxPlay.';

  @override
  String get iosAirPlayStart => 'Iniciar receptor AirPlay';

  @override
  String get iosAirPlayStop => 'Detener receptor';

  @override
  String get iosAirPlayStatusStopped => 'Detenido';

  @override
  String get iosAirPlayStatusStarting => 'Iniciando...';

  @override
  String get iosAirPlayStatusListening => 'Esperando iPhone / iPad';

  @override
  String get iosAirPlayStatusMirroring => 'Transmitiendo';

  @override
  String get iosAirPlayStatusError => 'Error';

  @override
  String iosEnvUxPlayReady(String source) {
    return 'UxPlay listo ($source)';
  }

  @override
  String get iosEnvUxPlayMissing => 'UxPlay no encontrado';

  @override
  String get iosEnvUxPlayMissingHint =>
      'Instala UxPlay (Windows: uxplay-windows / MSYS2; macOS: brew install uxplay; Linux: apt install uxplay) o selecciona el ejecutable manualmente.';

  @override
  String get iosEnvBrowseUxPlay => 'Seleccionar uxplay';

  @override
  String get iosEnvClearUxPlay => 'Restablecer';

  @override
  String get iosEnvBonjourNative => 'mDNS: nativo de macOS';

  @override
  String get iosEnvBonjourRunning => 'Bonjour: en ejecución';

  @override
  String get iosEnvBonjourStopped => 'Bonjour: detenido';

  @override
  String get iosEnvBonjourMissing => 'Bonjour: ausente (requerido en Windows)';

  @override
  String iosEnvUsbBridgeReady(String tool) {
    return 'Puente USB: $tool';
  }

  @override
  String get iosEnvUsbBridgeMissing =>
      'Puente USB: ninguno (WDA Wi-Fi disponible)';

  @override
  String get iosReceiverNameLabel => 'Nombre del receptor AirPlay';

  @override
  String get iosResolutionLabel => 'Resolución';

  @override
  String get iosFpsLabel => 'FPS';

  @override
  String get iosAudioToggle => 'Reenviar audio del dispositivo';

  @override
  String get iosLowLatencyToggle => 'Modo baja latencia';

  @override
  String get iosPinToggle => 'Requerir PIN de 4 dígitos';

  @override
  String get iosPinCodeHint => '4 dígitos (vacío = aleatorio)';

  @override
  String iosActivePinBanner(String pin) {
    return 'PIN AirPlay activo: $pin';
  }

  @override
  String iosConnectedDeviceLabel(String name) {
    return 'Conectado: $name';
  }

  @override
  String get iosAirPlayGuideTitle => 'Cómo duplicar (iPhone y iPad)';

  @override
  String iosAirPlayGuideSteps(String name) {
    return '1. Conecta el PC y el iPhone/iPad a la misma red Wi-Fi.\n2. Haz clic en \"Iniciar receptor AirPlay\" arriba.\n3. Abre el Centro de control en iPhone/iPad → Duplicar pantalla → selecciona \"$name\".';
  }

  @override
  String get iosAirPlayConsoleTitle => 'Registros del receptor AirPlay';

  @override
  String get iosWdaCardTitle =>
      'Control táctil y de teclado por software (WDA)';

  @override
  String get iosWdaCardDesc =>
      'Toques, deslizamientos, desplazamiento, escritura y botones con precisión de píxel para iOS y iPadOS sin hardware extra.';

  @override
  String get iosWdaEndpointLabel => 'URL de WebDriverAgent';

  @override
  String get iosWdaMjpegPortLabel => 'Puerto MJPEG';

  @override
  String get iosWdaAutoForwardUsb => 'Reenvío USB automático (8100 / 9100)';

  @override
  String get iosWdaConnect => 'Conectar WDA';

  @override
  String get iosWdaConnecting => 'Conectando...';

  @override
  String get iosWdaDisconnect => 'Desconectar';

  @override
  String get iosWdaStatusConnected => 'WDA conectado';

  @override
  String get iosWdaStatusDisconnected => 'Desconectado';

  @override
  String get iosWdaTransportMjpeg => 'MJPEG en vivo';

  @override
  String get iosWdaTransportPoll => 'Sincronización por captura';

  @override
  String get iosWdaUsbForwardedBadge => 'Túnel USB';

  @override
  String get iosWdaCanvasEmptyTitle =>
      'Lienzo interactivo de control iOS / iPadOS';

  @override
  String get iosWdaCanvasEmptyHint =>
      'Conecta WebDriverAgent arriba para tocar, mantener presionado, deslizar, hacer scroll y escribir directamente sobre tu iPhone o iPad.\nConsejo: combínalo con AirPlay 2 a la izquierda para video/audio a 60fps + control preciso.';

  @override
  String get iosWdaCanvasInteractionHint =>
      'Clic = Tocar · Mantener = Presión larga · Arrastrar = Deslizar · Rueda = Desplazar';

  @override
  String get iosWdaActionHome => 'Inicio';

  @override
  String get iosWdaActionLock => 'Bloquear';

  @override
  String get iosWdaActionUnlock => 'Desbloquear';

  @override
  String get iosWdaActionVolDown => 'Vol -';

  @override
  String get iosWdaActionVolUp => 'Vol +';

  @override
  String get iosWdaActionRefreshSize => 'Sincronizar rotación';

  @override
  String get iosWdaActionScreenshot => 'Captura';

  @override
  String iosWdaScreenshotSaved(String path) {
    return 'Captura de iOS guardada: $path';
  }

  @override
  String get iosWdaTypeHint => 'Escribe texto para enviar al iPhone / iPad...';

  @override
  String get iosWdaSendTextBtn => 'Enviar';

  @override
  String get iosWdaSetupGuideTitle =>
      'Cómo activar el control WDA (configuración inicial)';

  @override
  String get iosWdaSetupGuideBody =>
      '1. Activa el Modo de desarrollador en iPhone/iPad (Ajustes → Privacidad y seguridad → Modo de desarrollador).\n2. Instala y ejecuta Appium WebDriverAgent (WDA) en el dispositivo.\n3. Conéctalo por USB con iproxy / pymobiledevice3 / go-ios (reenvío automático a 127.0.0.1:8100) o introduce la URL WDA de Wi-Fi.';

  @override
  String get iosTabAirPlay => 'Apple AirPlay';

  @override
  String get iosDownloadUxPlay => 'Descargar UxPlay (1 clic)';

  @override
  String get iosInstallUxPlayBrew => 'Instalar con Homebrew';

  @override
  String get iosImportUxPlayZip => 'Importar ZIP local';

  @override
  String get iosRuntimeCardTitle => 'Motor AirPlay iOS / iPadOS (UxPlay)';

  @override
  String get iosRuntimeCardDesc =>
      'Incluido en lanzamientos de Windows o descargable en 1 clic (Personalizado → Gestionado → Integrado → PATH).';

  @override
  String get iosAirPlayListeningTileTitle => 'AirPlay esperando';

  @override
  String iosAirPlayListeningTileSubtitle(String name) {
    return 'Duplicar pantalla → $name';
  }

  @override
  String get iosSourceBundled => 'Integrado';

  @override
  String get iosSourceManaged => 'Descargado';

  @override
  String get iosSourceCustom => 'Personalizado';

  @override
  String get iosOpenIosPanel => 'Abrir panel de control';

  @override
  String get iosOnboardingBtn => 'Duplicar iPhone / iPad';

  @override
  String get iosOnboardingCardTitle =>
      'Duplicación y control para iOS / iPadOS';

  @override
  String get iosOnboardingCardSubtitle =>
      'AirPlay 2 sin firmas (60fps + audio) y control táctil/teclado WDA por software. Conecta por USB o activa AirPlay para verlo en Dispositivos.';

  @override
  String get guideBtnTooltip => 'Guía rápida y funciones';

  @override
  String get guideDialogTitle => 'Guía rápida de fScrcpy';

  @override
  String get guideDialogSubtitle =>
      'Revisa los flujos principales y accede en cualquier momento a las guías de Android, iOS / iPadOS, IDE y Archivos.';

  @override
  String get guideAndroidTitle =>
      'Duplicación Android y depuración inalámbrica';

  @override
  String get guideAndroidDesc =>
      'Conecta por USB o empareja con QR/código (Android 11+). Haz doble clic en cualquier dispositivo para duplicar con teclado UHID.';

  @override
  String get guideAndroidShortcutsBtn => 'Guía de atajos';

  @override
  String get guideIosSettingsBtn => 'Ajustes iOS';

  @override
  String get guideFilesTitle =>
      'Archivos de doble panel, Logcat y Máquina del tiempo';

  @override
  String get guideFilesDesc =>
      'Selección por marco y arrastre entre paneles, Logcat a 60fps con selector de apps, grabación en búfer de 30s y paquetes de fallos.';

  @override
  String get guideFilesBtn => 'Guía de archivos';
}
