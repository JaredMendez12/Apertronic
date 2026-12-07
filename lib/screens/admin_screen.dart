import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import '../core/app_theme.dart';
import '../models/authorized_user.dart';
import '../providers/app_provider.dart';
import '../services/auth_service.dart';

/// Admin Dashboard — User management with real-time controls.
/// Exclusive view for 'admin' role with slidable delete and toggle switches.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header ───
            _buildHeader(context),
            const SizedBox(height: 8),

            // ─── Stats Bar ───
            _buildStatsBar(),
            const SizedBox(height: 16),

            // ─── User List ───
            Expanded(child: _buildUserList(provider)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: Color(0xFF00E5FF),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Panel de Control',
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Gestiona los usuarios autorizados del sistema',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsBar() {
    return StreamBuilder<List<AuthorizedUser>>(
      stream: AuthService().allUsersStream(),
      builder: (context, snapshot) {
        final users = snapshot.data ?? [];
        final activeCount = users.where((u) => u.estado).length;
        final totalCount = users.length;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              _buildStatChip(
                Icons.people_alt_rounded,
                '$totalCount',
                'Registrados',
                const Color(0xFF00E5FF),
              ),
              const SizedBox(width: 12),
              _buildStatChip(
                Icons.check_circle_rounded,
                '$activeCount',
                'Activos',
                const Color(0xFF00BFA5),
              ),
              const SizedBox(width: 12),
              _buildStatChip(
                Icons.block_rounded,
                '${totalCount - activeCount}',
                'Inactivos',
                Colors.redAccent,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatChip(IconData icon, String count, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1C2138),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              count,
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: color.withValues(alpha: 0.8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserList(AppProvider provider) {
    return StreamBuilder<List<AuthorizedUser>>(
      stream: provider.authService.allUsersStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF00E5FF)),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
                const SizedBox(height: 12),
                Text(
                  'Error al cargar usuarios',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${snapshot.error}',
                  style: GoogleFonts.inter(fontSize: 13, color: Colors.white.withValues(alpha: 0.4)),
                ),
              ],
            ),
          );
        }

        final users = snapshot.data ?? [];

        if (users.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.person_off_rounded, size: 64,
                    color: Colors.white.withValues(alpha: 0.2)),
                const SizedBox(height: 16),
                Text(
                  'Sin usuarios registrados',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          itemCount: users.length,
          itemBuilder: (context, index) {
            return _buildUserCard(context, users[index], provider);
          },
        );
      },
    );
  }

  Widget _buildUserCard(
      BuildContext context, AuthorizedUser user, AppProvider provider) {
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm', 'es');
    final formattedDate = dateFormat.format(user.fechaRegistro.toDate());

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Slidable(
        key: ValueKey(user.uid),
        endActionPane: user.isAdmin
            ? null
            : ActionPane(
                motion: const BehindMotion(),
                children: [
                  SlidableAction(
                    onPressed: (_) => _confirmDelete(context, user, provider),
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                    icon: Icons.delete_rounded,
                    label: 'Eliminar',
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                ],
              ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1C2138),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: user.estado
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.redAccent.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              // Avatar
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: user.isAdmin
                      ? const LinearGradient(
                          colors: [Color(0xFF00E5FF), Color(0xFF00BFA5)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : user.estado
                          ? const LinearGradient(
                              colors: [
                                Color(0xFF00BFA5),
                                Color(0xFF00BFA5),
                              ],
                            )
                          : const LinearGradient(
                              colors: [
                                Colors.white12,
                                Colors.white10,
                              ],
                            ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    user.nombre.isNotEmpty
                        ? user.nombre[0].toUpperCase()
                        : '?',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            user.nombre,
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (user.isAdmin)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00E5FF).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'ADMIN',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF00E5FF),
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formattedDate,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),
              ),

              // Toggle Switch (not for admin)
              if (!user.isAdmin) ...[
                const SizedBox(width: 8),
                Switch.adaptive(
                  value: user.estado,
                  onChanged: (value) =>
                      provider.toggleUserAccess(user.uid, value),
                  activeTrackColor: const Color(0xFF00BFA5).withValues(alpha: 0.3),
                  activeColor: const Color(0xFF00BFA5),
                  inactiveThumbColor: Colors.white30,
                  inactiveTrackColor: Colors.white.withValues(alpha: 0.05),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(
      BuildContext context, AuthorizedUser user, AppProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C2138),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '¿Eliminar usuario?',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: Colors.white),
        ),
        content: Text(
          '¿Estás seguro de eliminar a "${user.nombre}" del sistema? Esta acción no se puede deshacer.',
          style: GoogleFonts.inter(fontSize: 14, color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancelar',
              style: GoogleFonts.inter(color: Colors.white.withValues(alpha: 0.4)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              provider.removeUser(user.uid);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Eliminar',
              style: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
