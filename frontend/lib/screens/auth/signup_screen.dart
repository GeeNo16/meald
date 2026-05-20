import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/auth_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  String _role = 'trainee';
  bool _isLoading = false;
  bool _obscure = true;

  final _loginCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _surnameCtrl = TextEditingController();
  final _trainerIdCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();

  @override
  void dispose() {
    _loginCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    _surnameCtrl.dispose();
    _trainerIdCtrl.dispose();
    _ageCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final data = <String, dynamic>{
      'role': _role,
      'login': _loginCtrl.text.trim(),
      'password': _passCtrl.text,
      'name': _nameCtrl.text.trim(),
      'surname': _surnameCtrl.text.trim(),
      if (_ageCtrl.text.isNotEmpty) 'age': int.tryParse(_ageCtrl.text),
    };

    if (_role == 'trainee') {
      data['trainer_id'] = int.tryParse(_trainerIdCtrl.text.trim());
      if (_weightCtrl.text.isNotEmpty) {
        data['weight'] = int.tryParse(_weightCtrl.text);
      }
      if (_heightCtrl.text.isNotEmpty) {
        data['height'] = int.tryParse(_heightCtrl.text);
      }
    }

    try {
      final api = ref.read(apiServiceProvider);
      await api.register(data);
      await ref.read(authProvider.notifier).login(
            _loginCtrl.text.trim(),
            _passCtrl.text,
          );
      if (mounted) {
        final state = ref.read(authProvider);
        if (state is AuthError) showError(context, state.message);
      }
    } on Exception catch (e) {
      if (mounted) showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/login'),
        ),
        title: const Text('Регистрация'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Role selector
                    _RoleSelector(
                      selected: _role,
                      onChanged: (v) => setState(() => _role = v),
                    ),
                    const SizedBox(height: 24),

                    _buildLabel('Основная информация'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(labelText: 'Имя'),
                            validator: (v) =>
                                v == null || v.trim().isEmpty ? 'Обязательное поле' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _surnameCtrl,
                            decoration: const InputDecoration(labelText: 'Фамилия'),
                            validator: (v) =>
                                v == null || v.trim().isEmpty ? 'Обязательное поле' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _loginCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Логин',
                        hintText: 'Только латиница, цифры и _',
                        prefixIcon: Icon(Icons.alternate_email),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Обязательное поле';
                        if (v.length < 3) return 'Минимум 3 символа';
                        if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(v)) {
                          return 'Только латиница, цифры и _';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passCtrl,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: 'Пароль',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Обязательное поле';
                        if (v.length < 8) return 'Минимум 8 символов';
                        if (v.isAlphaOnly || v.isDigitOnly) {
                          return 'Должен содержать буквы и цифры';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _ageCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Возраст (необязательно)',
                        prefixIcon: Icon(Icons.cake_outlined),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return null;
                        final n = int.tryParse(v);
                        if (n == null || n < 10 || n > 100) return 'От 10 до 100';
                        return null;
                      },
                    ),

                    if (_role == 'trainee') ...[
                      const SizedBox(height: 24),
                      _buildLabel('Данные тренирующегося'),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _trainerIdCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'ID тренера *',
                          hintText: 'Введите ID тренера',
                          prefixIcon: Icon(Icons.fitness_center),
                          helperText: 'Спросите у тренера его ID в приложении',
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Обязательное поле для ученика';
                          if (int.tryParse(v.trim()) == null) return 'Введите числовой ID';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _weightCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Вес (кг)',
                                prefixIcon: Icon(Icons.monitor_weight_outlined),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return null;
                                final n = int.tryParse(v);
                                if (n == null || n < 30 || n > 300) return 'От 30 до 300';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _heightCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Рост (см)',
                                prefixIcon: Icon(Icons.height),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return null;
                                final n = int.tryParse(v);
                                if (n == null || n < 100 || n > 250) return 'От 100 до 250';
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 32),
                    PrimaryButton(
                      label: 'Создать аккаунт',
                      onPressed: _submit,
                      isLoading: _isLoading,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Уже есть аккаунт? ',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: AppTheme.grey600),
                        ),
                        TextButton(
                          onPressed: () => context.go('/login'),
                          child: const Text('Войти'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.grey600,
              fontWeight: FontWeight.w600,
            ),
      );
}

class _RoleSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _RoleSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Я регистрируюсь как', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _RoleTile(
                role: 'trainee',
                icon: Icons.directions_run,
                label: 'Ученик',
                subtitle: 'Веду дневник питания',
                selected: selected == 'trainee',
                onTap: () => onChanged('trainee'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _RoleTile(
                role: 'trainer',
                icon: Icons.fitness_center,
                label: 'Тренер',
                subtitle: 'Проверяю питание учеников',
                selected: selected == 'trainer',
                onTap: () => onChanged('trainer'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RoleTile extends StatelessWidget {
  final String role;
  final IconData icon;
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _RoleTile({
    required this.role,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFEDE6) : AppTheme.grey100,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.grey200,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? AppTheme.primary : AppTheme.grey400, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? AppTheme.primary : AppTheme.grey800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11, color: AppTheme.grey600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

extension on String {
  bool get isAlphaOnly => RegExp(r'^[a-zA-Z]+$').hasMatch(this);
  bool get isDigitOnly => RegExp(r'^[0-9]+$').hasMatch(this);
}
