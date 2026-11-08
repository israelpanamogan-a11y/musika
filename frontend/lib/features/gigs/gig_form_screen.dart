import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/widgets/musika_widgets.dart';

class GigFormScreen extends ConsumerStatefulWidget {
  final String? gigId;
  const GigFormScreen({super.key, this.gigId});
  @override
  ConsumerState<GigFormScreen> createState() => _GigFormScreenState();
}

class _GigFormScreenState extends ConsumerState<GigFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _genre = TextEditingController();
  final _location = TextEditingController();
  final _date = TextEditingController();
  final _budget = TextEditingController();
  final _desc = TextEditingController();
  bool _busy = false;
  String? _error;
  bool _loaded = false;

  bool get _isEdit => widget.gigId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _fetch();
    } else {
      _loaded = true;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _genre.dispose();
    _location.dispose();
    _date.dispose();
    _budget.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    try {
      final res = await ref.read(dioProvider).get('/gigs/${widget.gigId}');
      final g = Gig.fromJson(res.data as Map<String, dynamic>);
      _title.text = g.title;
      _genre.text = g.genreNeeded;
      _location.text = g.location;
      _date.text = g.date ?? '';
      _budget.text = g.budget.toStringAsFixed(g.budget % 1 == 0 ? 0 : 2);
      _desc.text = g.description;
      setState(() => _loaded = true);
    } on DioException catch (e) {
      setState(() { _error = parseDioError(e).message; _loaded = true; });
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(context: context, initialDate: now, firstDate: now, lastDate: now.add(const Duration(days: 365 * 2)));
    if (picked != null) {
      _date.text = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() { _busy = true; _error = null; });
    final payload = {
      'title': _title.text.trim(),
      'genre_needed': _genre.text.trim(),
      'location': _location.text.trim(),
      'date': _date.text.trim().isEmpty ? null : _date.text.trim(),
      'budget': _budget.text.trim(),
      'description': _desc.text.trim(),
    };
    try {
      final dio = ref.read(dioProvider);
      if (_isEdit) {
        await dio.put('/gigs/${widget.gigId}', data: payload);
        if (mounted) context.go('/gigs/${widget.gigId}');
      } else {
        final res = await dio.post('/gigs', data: payload);
        final gig = Gig.fromJson(res.data as Map<String, dynamic>);
        if (mounted) context.go('/gigs/${gig.id}');
      }
    } on DioException catch (e) {
      setState(() => _error = parseDioError(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const LoadingView();
    return pagePadding(
      maxWidth: 620,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(_isEdit ? 'Edit gig' : 'Post a gig', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 4),
              const Text('Tell musicians what you need. Budget in ₱.', style: TextStyle(color: Color(0xFF9BA5A0))),
              if (_error != null) ...[const SizedBox(height: 12), Text(_error!, style: const TextStyle(color: Color(0xFFFF9296)))],
              const SizedBox(height: 14),
              TextFormField(key: const Key('gigTitle'), controller: _title, decoration: const InputDecoration(labelText: 'Title *'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Title is required' : null),
              const SizedBox(height: 12),
              TextFormField(controller: _genre, decoration: const InputDecoration(labelText: 'Genre needed (e.g., Acoustic, Band)'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Genre is required' : null),
              const SizedBox(height: 12),
              TextFormField(controller: _location, decoration: const InputDecoration(labelText: 'Location *'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Location is required' : null),
              const SizedBox(height: 12),
              TextFormField(controller: _date, readOnly: true, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)', suffixIcon: Icon(Icons.calendar_today, size: 18)), onTap: _pickDate),
              const SizedBox(height: 12),
              TextFormField(controller: _budget, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Budget (₱) *', prefixText: '₱'), validator: (v) => (v == null || double.tryParse(v.replaceAll(',', '')) == null || double.parse(v.replaceAll(',', '')) < 0) ? 'Enter a valid budget' : null),
              const SizedBox(height: 12),
              TextFormField(controller: _desc, maxLines: 4, decoration: const InputDecoration(labelText: 'Description')),
              const SizedBox(height: 16),
              ElevatedButton(key: const Key('gigSubmit'), onPressed: _busy ? null : _submit, child: Text(_busy ? 'Saving…' : (_isEdit ? 'Save changes' : 'Post gig'))),
            ]),
          ),
        ),
      ),
    );
  }
}
