// lib/screens/projects/project_list_screen.dart
// Dashboard / project list — main screen after login

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/project_provider.dart';
import '../../models/project_model.dart';
import '../../services/auth_service.dart';
import '../../utils/app_theme.dart';
import 'create_project_screen.dart';
import '../summary/project_summary_screen.dart';

class ProjectListScreen extends StatelessWidget {
  const ProjectListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PlasterPro'),
        actions: [
          // Sync indicator
          Consumer<ProjectProvider>(
            builder: (ctx, prov, _) => prov.isLoading
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    ),
                  )
                : IconButton(
                    icon: const Icon(Icons.sync),
                    tooltip: 'Sync',
                    onPressed: () =>
                        context.read<ProjectProvider>().syncFromCloud(),
                  ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
            onPressed: () => context.read<AuthService>().signOut(),
          ),
        ],
      ),
      body: Consumer<ProjectProvider>(
        builder: (ctx, provider, _) {
          if (provider.projects.isEmpty) {
            return const _EmptyState();
          }
          return ListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 80),
            itemCount: provider.projects.length,
            itemBuilder: (ctx, i) =>
                _ProjectCard(project: provider.projects[i]),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CreateProjectScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('New Project'),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final Project project;
  const _ProjectCard({required this.project});

  @override
  Widget build(BuildContext context) {
    final netArea = project.netPlasterArea;
    final hasEstimate = project.initialPricePerSqft > 0;
    final dateStr = DateFormat('dd MMM yyyy').format(project.date);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProjectSummaryScreen(project: project),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Material badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: project.materialType == 'Naturoplast'
                          ? AppTheme.primary.withOpacity(0.12)
                          : AppTheme.accent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      project.materialType,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: project.materialType == 'Naturoplast'
                            ? AppTheme.primary
                            : const Color(0xFF9A5F00),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      project.buildingType,
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary),
                    ),
                  ),
                  const Spacer(),
                  Text(dateStr,
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                project.name,
                style: Theme.of(context).textTheme.titleLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (project.clientName.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  project.clientName,
                  style: const TextStyle(
                      fontSize: 13, color: AppTheme.textSecondary),
                ),
              ],
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  _Stat(
                    label: 'Net Area',
                    value: '${netArea.toStringAsFixed(1)} sqft',
                    icon: Icons.square_foot,
                  ),
                  const SizedBox(width: 20),
                  _Stat(
                    label: 'Rooms',
                    value: '${project.roomIds.length}',
                    icon: Icons.meeting_room_outlined,
                  ),
                  if (hasEstimate) ...[
                    const SizedBox(width: 20),
                    _Stat(
                      label: 'Budget',
                      value:
                          '₹${_formatNum(project.estimatedBudget)}',
                      icon: Icons.currency_rupee,
                    ),
                  ],
                  const Spacer(),
                  // Sync indicator dot
                  Icon(
                    project.syncedToCloud
                        ? Icons.cloud_done
                        : Icons.cloud_upload_outlined,
                    size: 16,
                    color: project.syncedToCloud
                        ? AppTheme.success
                        : AppTheme.textSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatNum(double n) {
    if (n >= 100000) return '${(n / 100000).toStringAsFixed(1)}L';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toStringAsFixed(0);
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _Stat({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 12, color: AppTheme.primary),
            const SizedBox(width: 3),
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textSecondary)),
          ],
        ),
        Text(value,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary)),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.construction, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('No projects yet',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: AppTheme.textSecondary)),
          const SizedBox(height: 8),
          const Text('Tap + to create your first project',
              style: TextStyle(color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}
