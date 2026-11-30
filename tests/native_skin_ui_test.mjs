import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
const read = p => fs.readFileSync(new URL('../'+p,import.meta.url),'utf8');
const ctx={};vm.createContext(ctx);vm.runInContext(read('src/qml/SkinCatalog.js').replace('.pragma library',''),ctx);
assert.equal(ctx.packs.length,6);
for(let i=0;i<6;i++) {
 const p=ctx.create(i);assert.equal(p.schema,'bsi.skin');assert.equal(p.base,ctx.packs[i].id);
 p.name='My custom name';p.radius=19;assert.equal(ctx.create(i).name,ctx.packs[i].name,'drafts must not mutate the catalog');
}
const icons={};vm.createContext(icons);vm.runInContext(read('src/qml/Icons.js').replace('.pragma library',''),icons);
assert.equal(icons.dashboard,'$nucleo:grid');
assert.equal(icons.icon(icons.dashboard,'#aabbcc'),'qrc:/qt/qml/BSICustomizer/nucleo-glass/grid.svg');
const a=decodeURIComponent(icons.icon("<path d='M1 1'/>",'#aabbcc','line'));
const b=decodeURIComponent(icons.icon("<path d='M1 1'/>",'#aabbcc','bold'));
assert.ok(a.includes("stroke-width='1.7'"));assert.ok(b.includes("stroke-width='2.8'"));assert.notEqual(a,b);
assert.equal(icons.icon('$nucleo:bad/name','#fff'),'');
const cmake=read('CMakeLists.txt'),main=read('src/main.cpp'),qml=read('src/qml/pages/AddonsPage.qml');
assert.ok(cmake.includes('VERSION 4.0.1'));assert.ok(cmake.includes('"Build the Qt WebEngine Chromium workspace" ON'));
assert.ok(main.includes('!args.contains(QStringLiteral("--native-ui"))'));
assert.ok(read('.github/workflows/release.yml').includes('-DBSI_CHROMIUM_UI=ON'));
for(const name of ['SkinProfiles.cpp','SkinPreview.qml','SkinCatalog.js'])assert.ok(cmake.includes(name));
assert.ok(qml.includes('onExePathChanged'));assert.ok(!qml.includes('onPathsChanged'));
for(const action of ['skin-save','skin-load','queue-skin','dry-run','apply'])assert.ok(qml.includes('"'+action+'"'));
assert.ok(!qml.includes('backend.scanResources('),'entry must never scan');
assert.ok(qml.includes('onWorkspaceChanged() { page.plan = {}; }'),'revision changes invalidate the plan');
const backend=read('src/core/Backend.cpp');assert.ok(backend.indexOf('if (actionsLocked()) return lockedMap();',backend.indexOf('QVariantMap Backend::workspace'))<backend.indexOf('action == QLatin1String("queue-skin")'));
assert.ok(backend.includes('m_resourceFileHash != QCryptographicHash::hash(bytes,QCryptographicHash::Sha256)'));
assert.ok(backend.includes('m_workspaceOperations=pending'),'custom skin batches commit to queue only after validation');
assert.ok(qml.includes('Deploy player GUI components and icon families'));
assert.ok(ctx.create(0).playerUi);
assert.ok(qml.includes('skin-plan'));
assert.ok(read('src/core/PlayerSkinCompiler.cpp').includes('No palette-only success was staged'));
const login=read('src/qml/LoginGate.qml');for(const call of ['auth.startAuth0()','auth.continueSaved()','auth.completeManual(','auth.forgetSaved()']) assert.ok(login.includes(call));
assert.ok(!login.includes('authorized = true'));assert.ok(login.includes('tint: Theme.accent'),'login artwork follows the selected accent');assert.ok(read('src/qml/Theme.qml').includes('JetBrains Mono'));assert.ok(read('src/qml/Theme.qml').includes('Inter'));
console.log('PASS: native 4.0.1 defaults, six independent editable drafts, icon variants, authorization/manual callback retention, explicit mapping guard and stale-plan invalidation.');

const shell=read('src/qml/Main.qml'),lazy=read('src/qml/components/LazyFeature.qml');
assert.equal((shell.match(/LazyFeature \{/g)||[]).length,14,'all tools, including the named DLL patcher, keep a lazy route');
assert.ok(lazy.includes('active: authorized && (currentPage === pageIndex || visited)'));
assert.ok(lazy.includes('asynchronous: true'));
assert.ok(!shell.includes('backend.detectInstalls()'),'installation detection must be explicit on Home');
assert.ok(!shell.includes('visible: backend.busy'),'no modal busy curtain');
assert.ok(!read('src/qml/pages/UiPage.qml').includes('Component.onCompleted: reloadAll()'));
assert.ok(!read('src/qml/pages/ThemePage.qml').includes('page.reload();\n    }'));
assert.ok(!read('src/qml/components/CollectionCard.qml').includes('scale:'));
assert.ok(read('src/qml/components/CollectionCard.qml').includes('y: card.lifted ? -2 : 0'));
for(const token of ['#05050A','#E7ECF5','#00F2FE','#4FACFE','#A0A0B0']) assert.ok(read('src/qml/Theme.qml').includes(token));
assert.ok(read('src/qml/Theme.qml').includes('property color card: glassSurface') && read('src/qml/Theme.qml').includes('property color raised: glassRaised'), 'semantic page surfaces reuse the translucent glass materials');
assert.ok(qml.includes('selectedDesignInspector') && qml.includes('collectionBento'));
console.log('PASS: exact control-center tokens, lazy authenticated routes, no entry scans, nonmodal busy status and bounded card interaction motion.');

const settings=read('src/core/SettingsManager.cpp');
const startup=settings.slice(settings.indexOf('SettingsManager::SettingsManager'),settings.indexOf('void SettingsManager::refreshFpsPath'));
assert.ok(!startup.includes('findBlueStacks(') && !startup.includes('refreshFpsPath();'),'no install/DLL scans before first paint');
for(const method of ['layoutTweaks','sidebarButtonRows','aboutPageState','detectInstalls','detectInstances','useInstall']) {
 const text=backend.slice(backend.indexOf('Backend::'+method+'('));
 assert.ok(text.slice(0,600).includes('!m_backgroundWorker'),method+' must not analyze files on the GUI thread');
}
console.log('PASS: saved-settings startup is scan-free; explicit install/layout/About reads use the isolated worker.');

assert.ok(read('src/qml/components/ActionButton.qml').includes('button.accent\n               ? (buttonArea.pressed ? Theme.primaryTextPressed : Theme.primaryText)'),'primary action labels follow contrast-aware accent foregrounds');
assert.ok(read('src/qml/components/LogPanel.qml').includes('logModel.clear()'),'expanded activity keeps the Clear workflow');

assert.ok(read('src/qml/components/CollectionCard.qml').includes('property bool lifted: cardHover.hovered'),'stationary hover bounds avoid edge lift/unlift feedback');

const backdrop=read('src/qml/components/ControlCenterBackdrop.qml');
assert.ok(backdrop.includes('Theme.backgroundMotion && !Theme.reduceMotion'));
assert.ok(backdrop.includes('animationAllowed && visible'));
assert.ok(!backdrop.includes('Timer {') && !backdrop.includes('onXChanged: requestPaint'));
assert.ok(shell.includes('window.active && window.visibility !== Window.Minimized'));
const strip=read('src/qml/components/LoadingStrip.qml');
assert.ok(strip.includes('busy && visible && animationAllowed && !Theme.reduceMotion'));
assert.ok(strip.includes('Theme.reduceMotion ? parent.width'));
assert.ok(read('src/core/ThemeManager.cpp').includes('appearance/reduceMotion'));
assert.ok(read('src/core/ThemeManager.cpp').includes('appearance/backgroundMotion'));
assert.ok(read('src/qml/pages/AppearancePage.qml').includes('reduceMotionToggle'));
console.log('PASS: persisted motion switches, inactive-window ambient guard, bounded cached background and nonmodal accessible loading strip.');

assert.ok(!shell.includes('label:"+"'), 'no duplicate lower Home shortcut');
assert.ok(!shell.includes('id: settingsButton'), 'no duplicate lower Settings shortcut');
assert.ok(!shell.includes('if(!navGroup.selected) window.navigatePage'), 'group headings do not duplicate the first child destination');
for (const name of ['TextField','TextArea','ComboBox','SpinBox','CheckBox','TabBar','TabButton']) {
 assert.ok(cmake.includes('Studio'+name+'.qml'));
 assert.ok(read('src/qml/components/Studio'+name+'.qml').includes('Theme.'));
}
console.log('PASS: unique sidebar destinations and shared rounded native form controls.');

const card=read('src/qml/components/Card.qml');
assert.ok(card.includes('h = Math.max(h, c)') && card.includes('w = Math.max(w, c)'), 'cards size to their largest child');
assert.ok(card.includes('Math.max(0, card.width - card.pad * 2)'), 'narrow cards never create negative content geometry');
const action=read('src/qml/components/ActionButton.qml');
assert.ok(action.includes('Keys.onEnterPressed') && action.includes('event.isAutoRepeat'), 'keyboard actions support Enter without repeat-triggering operations');
const winControls=read('src/qml/components/WinControls.qml');
const winControlsSizing=winControls.slice(0,winControls.indexOf('component WindowButton'));
assert.ok(winControlsSizing.includes('height: barHeight') && !winControlsSizing.includes('implicitWidth:') && !winControlsSizing.includes('implicitHeight:'), 'window-control row sets writable geometry without overriding read-only positioner sizing');
for (const operation of ['minimize','maximize','close']) assert.ok(winControls.includes('operation: "'+operation+'"'));
assert.ok(winControls.includes('Accessible.name: label') && winControls.includes('Restore down'));
assert.ok(shell.includes('window.activePageInfo.label') && shell.includes('WinControls { appWindow: window; barHeight: 32 }'), 'the native titlebar tracks the active tool and exposes full window controls');
assert.ok(!read('src/qml/components/SidebarButton.qml').includes('gradient.stops'), 'no behavior targets a non-existent Gradient.stops property');
const themeTokens=read('src/qml/Theme.qml');
assert.ok(themeTokens.includes('function contrastRatio(first, second)') && themeTokens.includes('function primaryTextFor(value)') && themeTokens.includes('relativeLuminance(value)'), 'accent labels choose the stronger WCAG contrast instead of a fixed tint');
assert.ok(read('src/qml/components/ActionButton.qml').includes('accentPressedGrad') && read('src/qml/components/ActionButton.qml').includes('Theme.primaryText'), 'primary actions use contrast-aware gradients and labels');
const dashboardPage=read('src/qml/pages/DashboardPage.qml');
const glassPanel=read('src/qml/components/GlassPanel.qml');
assert.ok(dashboardPage.includes('installationCard') && dashboardPage.includes('backupRestoreCard') && dashboardPage.includes('Restore from .bak') && dashboardPage.includes('backend.restoreBackup(backend.exePath)'), 'overview pairs installation selection with the native atomic restore flow');
assert.ok(glassPanel.includes('import QtQuick.Effects') && glassPanel.includes('MultiEffect') && glassPanel.includes('blurEnabled: panel.backdropSource !== null') && glassPanel.includes('GraphicsInfo.api !== GraphicsInfo.Software'), 'glass panels use a real Qt Quick Effects blur over the ambient backdrop with a software-renderer fallback');
for (const component of ['GlassPanel.qml','LiquidButton.qml','SidebarItem.qml']) assert.ok(cmake.includes(component), component+' is registered in the QML module');
assert.ok(shell.includes('navigationDensitySelector') && shell.includes('workspaceSegments') && shell.includes('premiumAction') && shell.includes('Qt.FramelessWindowHint'), 'the frameless shell exposes density, Theme/Installation segments and a premium-styled action');
assert.ok(read('src/core/ThemeManager.cpp').includes('defaultAccent = "#00f2fe"'), 'the saved default accent migrates to deep-space Liquid Glass cyan');
console.log('PASS: dynamic page chrome, accessible minimize/maximize/close controls, finite card sizing and single-fire keyboard actions.');

const backendSource=read('src/core/Backend.cpp');
const restoreImpl=backendSource.slice(backendSource.indexOf('QVariantMap Backend::restoreBackup('), backendSource.indexOf('QVariantMap Backend::rpcidFind('));
assert.ok(restoreImpl.includes('QSaveFile restored(path)') && restoreImpl.includes('setDirectWriteFallback(false)'));
assert.ok(restoreImpl.includes('The backup is empty; the selected file was left untouched.') && !restoreImpl.includes('QFile::remove(path)'), 'legacy restore is atomic and never deletes first');
assert.ok(restoreImpl.includes('invalidatePlayerAnalysis()'), 'successful legacy restore invalidates stale EXE caches and queued plans');
assert.ok(restoreImpl.includes('!targetInfo.isFile() || targetInfo.isSymLink()') && restoreImpl.includes('QtResources::clearPlayerQmlCache(path)'), 'legacy restore only replaces an existing regular target and invalidates player-side QML caches');
assert.ok(backendSource.includes('bool notifyWorkspaceChanged') && backendSource.includes('action != QLatin1String("history")'), 'read-only recovery refreshes keep a valid dry-run plan intact');
const instanceDetection=backendSource.slice(backendSource.indexOf('QVariantList Backend::detectInstances()'), backendSource.indexOf('// --------------------------------------------------------------------- theme'));
assert.ok(instanceDetection.includes('runBackground') && instanceDetection.includes('worker.detectInstances()') && instanceDetection.includes('}, false)'), 'instance detection stays off the GUI thread without invalidating reviewed batches');
const uiPage=read('src/qml/pages/UiPage.qml');
assert.ok(uiPage.includes('legacyBackupRestoreDialog') && uiPage.includes('onAccepted: page.restoreStockBackup()'));
assert.ok(uiPage.includes('if (response && response.ok)') && uiPage.includes('page.reloadAll()'), 'failed backup restore keeps recovery state; success refreshes every editor');
assert.ok(!uiPage.includes('backend.restoreBackup(backend.exePath);\n                                    page.panelNeedsBackup = false;'));
const backupsPage=read('src/qml/pages/BackupsPage.qml');
assert.ok(backupsPage.includes('function refreshSnapshots(showStatus)') && backupsPage.includes('if (response.ok)\n            page.refreshSnapshots(false)'));
const workspacePage=read('src/qml/pages/WorkspacePage.qml');
assert.ok(workspacePage.includes('function refreshHistory(showStatus)') && workspacePage.includes('page.refreshHistory(false)'));
assert.ok(read('src/selftest.cpp').includes('an empty backup is rejected without deleting or truncating the current target'));
assert.ok(read('src/selftest.cpp').includes('legacy restore refuses a missing target instead of creating a new file'));
const panelTest=read('tests/ui_page_settings_panel_test.py');
assert.ok(panelTest.includes('restoreBlocked') && panelTest.includes('a failed backup restore must keep the recovery hint visible'));
console.log('PASS: atomic backup recovery, successful-restore cache invalidation, confirmed recovery UI and background instance scanning.');
