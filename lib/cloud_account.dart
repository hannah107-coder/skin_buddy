import 'dart:async';

import 'package:flutter/material.dart';

import 'care_preferences.dart';
import 'cloud_api.dart';
import 'cloud_config.dart';
import 'cloud_sync.dart';

class CloudAccountGate extends StatefulWidget {
  const CloudAccountGate({
    super.key,
    required this.home,
    required this.switchReminders,
  });
  final Widget Function(
    CarePreferences prefs,
    Widget accountButton,
    PatientProfile? patient,
    VoidCallback? choosePatient,
  )
  home;
  final Future<void> Function(CarePreferences prefs, bool reset)
  switchReminders;

  @override
  State<CloudAccountGate> createState() => _CloudAccountGateState();
}

class _CloudAccountGateState extends State<CloudAccountGate>
    with WidgetsBindingObserver {
  final _guest = CarePreferences();
  late CarePreferences _active = _guest;
  CarePreferences? _family;
  List<PatientProfile> _patients = [];
  PatientProfile? _patient;
  late final _api = CloudApi(
    CloudConfig.apiKey,
    CloudConfig.databaseUrl,
    CloudConfig.bucket,
  );
  CareCloudSync? _sync;
  Timer? _next;
  bool _inForeground = true;
  bool _busy = false, _syncing = false;
  String _status = '尚未同步';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_apply(_guest));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _next?.cancel();
    _family?.onSaved = null;
    _api.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    if (_inForeground && _sync != null) {
      _schedule();
    } else {
      _next?.cancel();
    }
  }

  Future<void> _apply(CarePreferences prefs, {bool reset = true}) async {
    try {
      await widget.switchReminders(prefs, reset);
    } catch (_) {
      // Notification permission is managed by the existing reminder settings.
    }
  }

  String _message(Object error) =>
      error is CloudProblem ? error.message : '雲端操作未完成。請檢查網路後重試，手機上已儲存的資料仍保留。';

  void _toast(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  void _schedule() {
    _next?.cancel();
    if (_inForeground && _sync != null && mounted) {
      _next = Timer(const Duration(seconds: 2), () => unawaited(_push()));
    }
  }

  Future<void> _push({bool manual = false}) async {
    final sync = _sync;
    if (sync == null || _busy || _syncing) return;
    setState(() {
      _syncing = true;
      _status = '正在同步…';
    });
    bool again = false;
    try {
      again = await sync.push();
      if (mounted) {
        setState(
          () => _status = again
              ? '有新變更待同步'
              : sync.syncsPhotos
              ? '已同步到雲端'
              : '文字紀錄已同步到雲端',
        );
        if (manual) _toast(_status);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _status = _message(error));
        if (manual) _toast(_status);
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
    if (again) _schedule();
  }

  Future<void> _enter() async {
    if (!CloudConfig.enabled) {
      _toast('尚未連接私人 Firebase。完成更新包內的 Firebase 設定後，就能註冊或登入。');
      return;
    }
    final session = await Navigator.of(context).push<CloudSession>(
      MaterialPageRoute(builder: (_) => _CloudLogin(api: _api)),
    );
    if (session == null || !mounted) return;
    final account = CarePreferences(uid: session.uid);
    final sync = CareCloudSync(_api, session, account);
    setState(() => _busy = true);
    final readStatus = sync.syncsPhotos ? '已讀取雲端紀錄' : '已讀取雲端文字紀錄';
    var status = readStatus;
    try {
      var empty = false;
      try {
        empty = await sync.open();
      } catch (error) {
        if ((await account.snapshot()).tag == null) rethrow;
        status = _message(error);
      }
      final old = empty
          ? await _guest.guestRecords()
          : const <String, String>{};
      if (!mounted) return;
      if (old.isNotEmpty && await _offerImport(sync.syncsPhotos)) {
        try {
          await sync.importGuest(old);
          status = sync.syncsPhotos ? '舊紀錄已複製，等待上傳' : '舊紀錄已複製，文字等待同步';
        } catch (error) {
          status = _message(error);
          _toast(status);
        }
      }
      if (!mounted) return;
      if (await sync.hasPending && status == readStatus) {
        status = '有本機變更等待同步';
      }
      await account.prepareFamily();
      final patients = await account.patients();
      final selectedId = await account.getString(CareKeys.selected);
      final selected =
          patients.where((p) => p.id == selectedId).firstOrNull ??
          patients.first;
      final profile = PatientCarePreferences(account, selected.id);
      await _apply(profile);
      if (!mounted) return;
      setState(() {
        _family = account..onSaved = _schedule;
        _patients = patients;
        _patient = selected;
        _active = profile;
        _sync = sync;
        _status = status;
      });
      if (await sync.hasPending) _schedule();
    } catch (error) {
      _toast(_message(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _offerImport(bool syncsPhotos) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('要匯入這部手機的舊紀錄嗎？'),
          content: Text(
            syncsPhotos
                ? '帳號目前沒有紀錄。照護紀錄與照片會複製到目前帳號並同步到私人雲端，訪客原本的紀錄會留在這部手機。'
                : '帳號目前沒有紀錄。訪客的照護紀錄與照片會複製到目前帳號，只有文字紀錄會同步到私人雲端。原本的訪客紀錄仍留在這部手機。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('從空白開始'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('匯入並同步'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _account() async {
    if (_busy) return;
    final sync = _sync;
    if (sync == null) return _enter();
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('帳號與雲端同步'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(sync.session.email),
            const SizedBox(height: 12),
            Text(_status),
            const SizedBox(height: 8),
            if (!sync.syncsPhotos) ...[
              const Text('照片只保存在拍攝或加入照片的手機。其他手機可查看已同步的文字紀錄。'),
              const SizedBox(height: 8),
            ],
            const Text('App 開啟且有網路時會同步。登出後，已存的紀錄仍留在此帳號。'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('返回'),
          ),
          TextButton(
            onPressed: _syncing ? null : () => Navigator.pop(context, 'logout'),
            child: const Text('登出'),
          ),
          FilledButton(
            onPressed: _syncing ? null : () => Navigator.pop(context, 'sync'),
            child: const Text('立即同步'),
          ),
        ],
      ),
    );
    if (!mounted || _syncing || _busy) return;
    if (selected == 'sync') return _push(manual: true);
    if (selected == 'logout') {
      setState(() => _busy = true);
      _next?.cancel();
      final pending = await sync.hasPending.catchError((Object _) => true);
      if (!mounted) return;
      if (pending) {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('還有紀錄沒有同步'),
            content: const Text('登出後，這些紀錄仍留在這部手機的帳號空間。用同一帳號重新登入，就能再次同步。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('仍要登出'),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (confirm != true) {
          setState(() => _busy = false);
          return;
        }
      }
      await _apply(_guest);
      if (!mounted) return;
      setState(() {
        _family?.onSaved = null;
        _family = null;
        _patient = null;
        _patients = [];
        _active = _guest;
        _sync = null;
        _busy = false;
      });
    }
  }

  Future<String?> _editPatient(PatientProfile? patient) async {
    String input = patient?.name ?? PatientProfile.nextName(_patients);
    final key = GlobalKey<FormState>();
    return showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(patient == null ? '新增患者' : '修改患者名稱'),
        content: Form(
          key: key,
          child: TextFormField(
            initialValue: input,
            maxLength: 24,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: '患者名稱或暱稱'),
            validator: (value) => PatientProfile.nameError(
              value ?? '',
              _patients.where((p) => p.id != patient?.id),
            ),
            onChanged: (value) => input = value,
            onFieldSubmitted: (_) {
              if (key.currentState!.validate()) {
                Navigator.pop(dialog, input.trim());
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) {
                Navigator.pop(dialog, input.trim());
              }
            },
            child: const Text('儲存'),
          ),
        ],
      ),
    );
  }

  Future<void> _choosePatient() async {
    final family = _family;
    if (_busy || family == null) return;
    final action =
        await showModalBottomSheet<({String action, PatientProfile? patient})>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (sheet) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                const ListTile(
                  title: Text('切換患者'),
                  subtitle: Text('每位患者都有自己的照護紀錄與提醒設定。切換前請先儲存正在編輯的紀錄。'),
                ),
                for (final patient in _patients)
                  ListTile(
                    leading: Icon(
                      patient.id == _patient?.id
                          ? Icons.check_circle
                          : Icons.person_outline,
                    ),
                    title: Text(patient.name),
                    selected: patient.id == _patient?.id,
                    onTap: () => Navigator.pop(sheet, (
                      action: 'switch',
                      patient: patient,
                    )),
                    trailing: IconButton(
                      tooltip: '修改 ${patient.name} 的名稱',
                      onPressed: () => Navigator.pop(sheet, (
                        action: 'rename',
                        patient: patient,
                      )),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                ListTile(
                  leading: const Icon(Icons.person_add_alt_1_outlined),
                  title: const Text('新增患者'),
                  subtitle: _patients.length >= PatientProfile.maxCount
                      ? const Text('此版最多 12 位患者')
                      : null,
                  enabled: _patients.length < PatientProfile.maxCount,
                  onTap: () =>
                      Navigator.pop(sheet, (action: 'add', patient: null)),
                ),
              ],
            ),
          ),
        );
    if (action == null || !mounted || _family != family) return;
    if (action.action == 'switch' && action.patient!.id == _patient?.id) return;
    String? name;
    if (action.action != 'switch') {
      name = await _editPatient(action.patient);
      if (!mounted || name == null || _family != family) return;
    }
    setState(() => _busy = true);
    try {
      final changed = action.action == 'switch'
          ? action.patient!
          : await family.savePatient(name!, id: action.patient?.id);
      final patients = await family.patients();
      final target = action.action == 'rename' && changed.id != _patient?.id
          ? patients.firstWhere((p) => p.id == _patient!.id)
          : changed;
      final switching = target.id != _patient?.id;
      final profile = switching
          ? PatientCarePreferences(family, target.id)
          : _active;
      if (switching) await family.setString(CareKeys.selected, target.id);
      if (action.action == 'rename') await _apply(profile, reset: false);
      if (!mounted) return;
      setState(() {
        _patients = patients;
        _patient = target;
        _active = profile;
      });
    } catch (error) {
      _toast(error is FormatException ? error.message : '未能更新患者，請重試。');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        if (await (_sync?.hasPending ?? Future.value(false)).catchError(
          (Object _) => false,
        )) {
          _schedule();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      KeyedSubtree(
        key: ValueKey((_active.uid, _patient?.id)),
        child: widget.home(
          _active,
          OutlinedButton.icon(
            onPressed: _busy ? null : _account,
            icon: Icon(
              _sync == null ? Icons.person_outline : Icons.cloud_outlined,
            ),
            label: Text(
              _sync == null ? '登入／註冊' : (_syncing ? '同步中…' : '帳號與雲端同步'),
            ),
          ),
          _patient,
          _patient == null ? null : _choosePatient,
        ),
      ),
      if (_busy) ...[
        const ModalBarrier(dismissible: false, color: Colors.black26),
        const Center(child: CircularProgressIndicator()),
      ],
    ],
  );
}

class _CloudLogin extends StatefulWidget {
  const _CloudLogin({required this.api});
  final CloudApi api;

  @override
  State<_CloudLogin> createState() => _CloudLoginState();
}

class _CloudLoginState extends State<_CloudLogin> {
  final _email = TextEditingController(), _password = TextEditingController();
  CloudSession? _awaiting;
  bool _busy = false, _create = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() operation) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await operation();
    } catch (error) {
      if (mounted) {
        setState(
          () => _message = error is CloudProblem
              ? error.message
              : '網路連線或登入服務未完成，請稍後再試。',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _emailValue {
    final value = _email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) {
      throw const CloudProblem('INVALID_EMAIL', '請先輸入有效的電子郵件。');
    }
    return value;
  }

  Future<void> _submit() => _run(() async {
    final email = _emailValue, password = _password.text;
    if (password.isEmpty || (_create && password.length < 8)) {
      throw const CloudProblem('PASSWORD', '請輸入密碼。註冊密碼至少 8 個字元。');
    }
    final create = _create;
    final session = await widget.api.login(email, password, create: create);
    if (!mounted) return;
    _password.clear();
    if (session.verified) {
      Navigator.pop(context, session);
      return;
    }
    setState(() => _awaiting = session);
    if (create) await widget.api.sendVerification(session);
    if (mounted) {
      setState(
        () => _message = create
            ? '已寄出驗證信。點信裡的連結後，回這裡確認。'
            : '這個信箱尚未驗證。請查看信箱，或重寄驗證信。',
      );
    }
  });

  Future<void> _check() => _run(() async {
    final session = _awaiting!;
    if (!await widget.api.verify(session)) {
      throw const CloudProblem('UNVERIFIED', '還沒有完成信箱驗證，請先點信裡的連結。');
    }
    if (mounted) Navigator.pop(context, session);
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('膚溫日誌帳號')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              if (_awaiting case final session?) ...[
                Text(
                  '驗證電子郵件',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(session.email),
                const SizedBox(height: 12),
                const Text('為了保護照護紀錄，驗證完成後才會啟用雲端同步。'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : _check,
                  child: const Text('已完成驗證'),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                          await widget.api.sendVerification(session);
                          if (mounted) {
                            setState(() => _message = '已重寄驗證信，請查看收件匣。');
                          }
                        }),
                  child: const Text('重寄驗證信'),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _awaiting = null;
                          _create = false;
                          _message = null;
                        }),
                  child: const Text('改用其他帳號'),
                ),
              ] else ...[
                Text(
                  _create ? '建立帳號' : '登入帳號',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text('登入後可私下備份照護紀錄，並用同一帳號在另一部手機讀取。'),
                const SizedBox(height: 20),
                TextField(
                  controller: _email,
                  enabled: !_busy,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: '電子郵件'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  enabled: !_busy,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: _create ? '密碼（至少 8 個字元）' : '密碼',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_create ? '註冊並寄驗證信' : '登入'),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _create = !_create;
                          _message = null;
                          _password.clear();
                        }),
                  child: Text(_create ? '已有帳號，回登入' : '建立新帳號'),
                ),
                if (!_create)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(() async {
                            await widget.api.resetPassword(_emailValue);
                            if (mounted) {
                              setState(() => _message = '若此信箱已註冊，系統會寄出密碼重設信。');
                            }
                          }),
                    child: const Text('忘記密碼'),
                  ),
              ],
              if (_busy) const LinearProgressIndicator(),
              if (_message case final message?) ...[
                const SizedBox(height: 12),
                Text(message, semanticsLabel: message),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
