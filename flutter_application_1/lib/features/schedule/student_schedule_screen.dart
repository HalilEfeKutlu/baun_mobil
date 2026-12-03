import 'package:flutter/material.dart';

import 'student_class.dart';
import 'student_schedule_repository.dart';

const _weekdays = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

class StudentScheduleScreen extends StatefulWidget {
  const StudentScheduleScreen({required this.repository, super.key});

  final StudentScheduleRepository repository;

  @override
  State<StudentScheduleScreen> createState() => _StudentScheduleScreenState();
}

class _StudentScheduleScreenState extends State<StudentScheduleScreen> {
  List<StudentClass> _classes = const [];
  bool _loading = true;
  int _selectedWeekday = DateTime.now().weekday;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    try {
      final classes = await widget.repository.loadClasses();
      if (!mounted) return;
      setState(() {
        _classes = classes;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ders programı yüklenemedi.')),
      );
    }
  }

  Future<void> _editClass([StudentClass? existing]) async {
    final edited = await showDialog<StudentClass>(
      context: context,
      builder: (_) => _StudentClassEditorDialog(existing: existing),
    );
    if (edited == null || !mounted) return;

    final hasConflict = _classes.any(
      (item) => StudentClass.overlaps(edited, item, ignoreId: edited.id),
    );
    if (hasConflict) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bu saat aralığında başka bir ders var.')),
      );
      return;
    }

    final updated = [..._classes.where((item) => item.id != edited.id), edited]
      ..sort(compareStudentClasses);
    await _save(updated);
  }

  Future<void> _deleteClass(StudentClass item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dersi programdan kaldır?'),
        content: Text('${item.name} kaydı silinecek.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kaldır'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _save(_classes.where((entry) => entry.id != item.id).toList());
  }

  Future<void> _save(List<StudentClass> classes) async {
    try {
      await widget.repository.saveClasses(classes);
      if (!mounted) return;
      setState(() => _classes = classes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ders programı kaydedilemedi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dayClasses =
        _classes.where((item) => item.weekday == _selectedWeekday).toList()
          ..sort(compareStudentClasses);

    return Scaffold(
      appBar: AppBar(title: const Text('Ders programım')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : () => _editClass(),
        icon: const Icon(Icons.add),
        label: const Text('Ders ekle'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                SizedBox(
                  height: 66,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    scrollDirection: Axis.horizontal,
                    itemCount: _weekdays.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final weekday = index + 1;
                      return ChoiceChip(
                        label: Text(_weekdays[index]),
                        selected: weekday == _selectedWeekday,
                        onSelected: (_) =>
                            setState(() => _selectedWeekday = weekday),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: dayClasses.isEmpty
                      ? _ScheduleEmptyState(
                          hasAnyClasses: _classes.isNotEmpty,
                          onAdd: () => _editClass(),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                          itemCount: dayClasses.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = dayClasses[index];
                            return Card(
                              child: ListTile(
                                onTap: () => _editClass(item),
                                leading: SizedBox(
                                  width: 58,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        StudentClass.formatMinute(
                                          item.startMinute,
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        StudentClass.formatMinute(
                                          item.endMinute,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF737E8C),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                title: Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  [item.location, item.instructor]
                                      .where((value) => value.isNotEmpty)
                                      .join(' · '),
                                ),
                                trailing: PopupMenuButton<String>(
                                  tooltip: 'Ders işlemleri',
                                  onSelected: (value) {
                                    if (value == 'edit') _editClass(item);
                                    if (value == 'delete') _deleteClass(item);
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Düzenle'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Sil'),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _ScheduleEmptyState extends StatelessWidget {
  const _ScheduleEmptyState({required this.hasAnyClasses, required this.onAdd});

  final bool hasAnyClasses;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasAnyClasses
                ? Icons.event_available_outlined
                : Icons.school_outlined,
            size: 48,
            color: const Color(0xFF547AA5),
          ),
          const SizedBox(height: 12),
          Text(
            hasAnyClasses
                ? 'Bu gün için ders eklenmemiş.'
                : 'Haftalık ders programını oluştur.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (!hasAnyClasses) ...[
            const SizedBox(height: 6),
            const Text(
              'Derslerin yalnızca bu cihazda saklanır.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF737E8C)),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Ders ekle'),
          ),
        ],
      ),
    ),
  );
}

class _StudentClassEditorDialog extends StatefulWidget {
  const _StudentClassEditorDialog({this.existing});

  final StudentClass? existing;

  @override
  State<_StudentClassEditorDialog> createState() =>
      _StudentClassEditorDialogState();
}

class _StudentClassEditorDialogState extends State<_StudentClassEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _location = TextEditingController(
    text: widget.existing?.location ?? '',
  );
  late final _instructor = TextEditingController(
    text: widget.existing?.instructor ?? '',
  );
  late int _weekday = widget.existing?.weekday ?? DateTime.now().weekday;
  late TimeOfDay _start = _timeOfDay(widget.existing?.startMinute ?? 9 * 60);
  late TimeOfDay _end = _timeOfDay(widget.existing?.endMinute ?? 10 * 60);
  String? _timeError;

  static TimeOfDay _timeOfDay(int minute) =>
      TimeOfDay(hour: minute ~/ 60, minute: minute % 60);

  int _minutes(TimeOfDay time) => time.hour * 60 + time.minute;

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    _instructor.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool start}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (start) {
        _start = selected;
      } else {
        _end = selected;
      }
      _timeError = null;
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_minutes(_end) <= _minutes(_start)) {
      setState(() => _timeError = 'Bitiş saati başlangıçtan sonra olmalı.');
      return;
    }
    Navigator.pop(
      context,
      StudentClass(
        id:
            widget.existing?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        name: _name.text.trim(),
        weekday: _weekday,
        startMinute: _minutes(_start),
        endMinute: _minutes(_end),
        location: _location.text.trim(),
        instructor: _instructor.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.existing == null ? 'Ders ekle' : 'Dersi düzenle'),
    content: SizedBox(
      width: 440,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                maxLength: 60,
                decoration: const InputDecoration(labelText: 'Ders adı *'),
                validator: (value) => value == null || value.trim().length < 2
                    ? 'Ders adını yaz.'
                    : null,
              ),
              DropdownButtonFormField<int>(
                initialValue: _weekday,
                decoration: const InputDecoration(labelText: 'Gün'),
                items: [
                  for (var index = 0; index < _weekdays.length; index++)
                    DropdownMenuItem(
                      value: index + 1,
                      child: Text(_weekdays[index]),
                    ),
                ],
                onChanged: (value) => setState(() => _weekday = value ?? 1),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(start: true),
                      icon: const Icon(Icons.schedule_outlined),
                      label: Text('Başlangıç ${_start.format(context)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(start: false),
                      icon: const Icon(Icons.schedule),
                      label: Text('Bitiş ${_end.format(context)}'),
                    ),
                  ),
                ],
              ),
              if (_timeError != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _timeError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              TextField(
                controller: _location,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Derslik (isteğe bağlı)',
                ),
              ),
              TextField(
                controller: _instructor,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Öğretim elemanı (isteğe bağlı)',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Vazgeç'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Kaydet')),
    ],
  );
}
