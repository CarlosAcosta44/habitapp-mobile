import 'package:flutter/material.dart';

enum LegalDocumentType { privacy, terms }

void showLegalDocumentSheet(BuildContext context, LegalDocumentType type) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _LegalDocumentSheet(type: type),
  );
}

class _LegalDocumentSheet extends StatelessWidget {
  final LegalDocumentType type;

  const _LegalDocumentSheet({required this.type});

  @override
  Widget build(BuildContext context) {
    final isPrivacy = type == LegalDocumentType.privacy;
    final title = isPrivacy ? 'Política de Privacidad' : 'Condiciones del Servicio';
    final url = isPrivacy
        ? 'https://habitapp-three.vercel.app/legal/privacy'
        : 'https://habitapp-three.vercel.app/legal/terms';
    final sections = isPrivacy ? _privacySections : _termsSections;
    final cs = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollController) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              Text(
                'Versión web: $url',
                style: TextStyle(fontSize: 11, color: cs.primary),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: sections.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 16),
                  itemBuilder: (_, index) {
                    final sec = sections[index];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sec.$1,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          sec.$2,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const List<(String, String)> _privacySections = [
  (
    '1. Información que recopilamos',
    'Recopilamos únicamente los datos necesarios para brindarte el servicio de seguimiento de hábitos: nombre, correo electrónico, foto de perfil opcional, registros de hábitos, rachas y tu participación voluntaria en comunidad o retos.',
  ),
  (
    '2. Uso de la información',
    'Tus datos se utilizan para calcular estadísticas de progreso, enviar recordatorios configurados por ti y habilitar el acompañamiento con tu entrenador vinculado cuando así lo autorices.',
  ),
  (
    '3. Seguridad y protección de datos',
    'Aplicamos cifrado en tránsito (HTTPS/TLS), autenticación segura basada en tokens JWT y políticas de seguridad a nivel de fila (RLS) en base de datos para proteger tu información personal.',
  ),
  (
    '4. Tus derechos',
    'Puedes consultar, actualizar o solicitar la eliminación de tu cuenta y datos personales en cualquier momento desde la aplicación o escribiendo a soporte de HabitApp.',
  ),
];

const List<(String, String)> _termsSections = [
  (
    '1. Aceptación de los términos',
    'Al crear una cuenta o utilizar HabitApp, aceptas cumplir estas Condiciones del Servicio y nuestra Política de Privacidad.',
  ),
  (
    '2. Uso adecuado de la plataforma',
    'HabitApp es una herramienta de bienestar y formación de hábitos. No sustituye diagnóstico ni tratamiento médico profesional. Te comprometes a mantener un trato respetuoso en foros y retos comunitarios.',
  ),
  (
    '3. Cuentas y seguridad',
    'Eres responsable de mantener la confidencialidad de tus credenciales de acceso y de la actividad realizada desde tu cuenta.',
  ),
  (
    '4. Moderación y disponibilidad',
    'El equipo administrador podrá moderar contenido que incumpla las normas de convivencia. Trabajamos continuamente para mantener la plataforma disponible y segura.',
  ),
];

