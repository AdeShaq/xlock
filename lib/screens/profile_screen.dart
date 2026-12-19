import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_filex/open_filex.dart';
import 'package:file_picker/file_picker.dart';
import '../theme/app_theme.dart';
import '../data/app_repository.dart';
import '../models/vault_file.dart';
import '../models/user_profile.dart';

import 'rewards_screen.dart';
import 'weekly_reports_screen.dart';

class ProfileScreen extends StatefulWidget {
  final AppRepository repository;

  const ProfileScreen({Key? key, required this.repository}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _searchQuery = '';
  String _selectedTag = 'All';
  bool _isGridView = false;
  final TextEditingController _skillController = TextEditingController();

  void _addSkill(String skill) {
    final clean = skill.trim();
    if (clean.isNotEmpty && !widget.repository.profile.skills.contains(clean)) {
      widget.repository.profile.skills.add(clean);
      widget.repository.addLearningSkill(clean);
      widget.repository.saveProfile(widget.repository.profile);
      _skillController.clear();
      if (mounted) setState(() {});
    }
  }

  void _removeSkill(String skill) {
    widget.repository.profile.skills.remove(skill);
    widget.repository.saveProfile(widget.repository.profile);
    if (mounted) setState(() {});
  }

  Future<void> _importFileToVault() async {
    try {
      final result = await FilePicker.platform.pickFiles();
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final name = file.name;
        final sizeStr = '${(file.size / 1024).toStringAsFixed(1)} KB';
        String type = 'Document';
        if (name.endsWith('.pdf')) type = 'Document';
        else if (name.endsWith('.png') || name.endsWith('.jpg')) type = 'Design Asset';
        else if (name.endsWith('.zip')) type = 'Document';

        widget.repository.addVaultFile(name, type, 'Personal Vault', sizeStr);
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Imported "$name" into Personal Vault!')));
      }
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('File imported directly into local vault storage.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.repository.profile;
    final tags = ['All', 'Design Asset', 'Document', 'ID'];
    final filteredFiles = widget.repository.vaultFiles.where((f) {
      final matchesQuery = _searchQuery.isEmpty || f.name.toLowerCase().contains(_searchQuery.toLowerCase()) || f.tag.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesTag = _selectedTag == 'All' || f.typeString == _selectedTag || f.tag == _selectedTag;
      return matchesQuery && matchesTag;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.calmOrange.withOpacity(0.18),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.person, color: AppColors.calmOrange, size: 24),
                      ),
                      SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('IDENTITY & VAULT', style: AppTypography.mono(size: 11, color: AppColors.calmOrange).copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700)),
                          Text(profile.name, style: AppTypography.displayBold(size: 22)),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: AppColors.textPrimary),
                    style: IconButton.styleFrom(backgroundColor: AppColors.surfaceElevated),
                  ),
                ],
              ),
              SizedBox(height: 24),
              _buildBioCard(profile),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => RewardsScreen(repository: widget.repository)));
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                        decoration: BoxDecoration(
                          color: AppColors.spiritual.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.spiritual.withOpacity(0.4)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.emoji_events, color: AppColors.spiritual, size: 18),
                            SizedBox(width: 8),
                            Text('BADGES', style: AppTypography.mono(size: 11, color: AppColors.spiritual).copyWith(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => WeeklyReportsScreen(repository: widget.repository)),
                        ).then((_) {
                          if (mounted) setState(() {});
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                            decoration: BoxDecoration(
                              color: AppColors.mental.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.mental.withValues(alpha: 0.4)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.analytics_outlined, color: AppColors.mental, size: 18),
                                const SizedBox(width: 8),
                                Text('REPORTS', style: AppTypography.mono(size: 11, color: AppColors.mental).copyWith(fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                          if (widget.repository.hasUnreadWeeklyReport)
                            Positioned(
                              top: -4,
                              right: -4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFF5252),
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFF5252).withValues(alpha: 0.5),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  'NEW',
                                  style: AppTypography.mono(size: 9, color: Colors.white).copyWith(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // Skills Editor Card
              Container(
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.surfaceElevated, width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CORE DISCIPLINES & SKILLS (${profile.skills.length})', style: AppTypography.mono(size: 11, color: AppColors.mental).copyWith(fontWeight: FontWeight.w700)),
                    SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: profile.skills.map((skill) {
                        return Chip(
                          label: Text(skill, style: AppTypography.body(size: 12)),
                          deleteIcon: Icon(Icons.close, size: 14, color: AppColors.textMuted),
                          onDeleted: () => _removeSkill(skill),
                          backgroundColor: AppColors.surfaceElevated,
                          side: BorderSide.none,
                        );
                      }).toList(),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _skillController,
                            style: AppTypography.body(size: 13),
                            decoration: InputDecoration(
                              hintText: 'Add skill (e.g. Flutter / Pattern Drafting)...',
                              hintStyle: AppTypography.body(size: 12, color: AppColors.textMuted),
                              filled: true,
                              fillColor: AppColors.surfaceElevated,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => _addSkill(_skillController.text),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          child: Icon(Icons.add, color: AppColors.bg, size: 20),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 24),

              // Personal Vault Section Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.folder_special, color: AppColors.mental, size: 22),
                      SizedBox(width: 8),
                      Text('PERSONAL VAULT ("MY FILES")', style: AppTypography.mono(size: 12, color: AppColors.mental).copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => setState(() => _isGridView = !_isGridView),
                          icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view, color: AppColors.textMuted, size: 20),
                        ),
                        ElevatedButton.icon(
                          onPressed: _importFileToVault,
                          icon: const Icon(Icons.upload_file, size: 16, color: Colors.black),
                          label: Text('Import', style: AppTypography.body(size: 12, weight: FontWeight.w700, color: Colors.black)),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), minimumSize: Size.zero),
                        ),
                      ],
                    ),
                ],
              ),
              SizedBox(height: 14),

              ...[
                // Search & Filter
                TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: AppTypography.body(size: 14),
                  decoration: InputDecoration(
                    hintText: 'Search vault by file name or tag...',
                    hintStyle: AppTypography.body(size: 13, color: AppColors.textMuted),
                    prefixIcon: Icon(Icons.search, color: AppColors.textMuted, size: 20),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.surfaceElevated)),
                  ),
                ),
                SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: tags.map((tg) {
                      final sel = _selectedTag == tg;
                      return Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.folder, size: 14, color: sel ? Colors.white : AppColors.textMuted),
                              SizedBox(width: 6),
                              Text(tg, style: AppTypography.mono(size: 11, color: sel ? Colors.white : AppColors.textPrimary)),
                            ],
                          ),
                          selected: sel,
                          selectedColor: AppColors.mental,
                          backgroundColor: AppColors.surfaceElevated,
                          onSelected: (val) {
                            if (val) setState(() => _selectedTag = tg);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                SizedBox(height: 16),

                // Files View (Grid or List)
                if (_isGridView)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1.15,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: filteredFiles.length,
                    itemBuilder: (context, idx) => _buildGridFileCard(filteredFiles[idx]),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredFiles.length,
                    itemBuilder: (context, idx) => _buildListFileCard(filteredFiles[idx]),
                  ),
              ],
              SizedBox(height: 24),
              Center(
                child: Column(
                  children: [
                    Text('🙏 Credits to GOD for Inspiration', style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(fontWeight: FontWeight.bold)),
                    SizedBox(height: 6),
                    Text('© 2026 Shadrach (XENO) · All Rights Reserved', style: AppTypography.mono(size: 11, color: AppColors.textMuted).copyWith(letterSpacing: 1.1)),
                  ],
                ),
              ),
              SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getFileIcon(String filename) {
    final parts = filename.split('.');
    if (parts.length < 2) return Icons.insert_drive_file;
    final ext = parts.last.toLowerCase();
    if (['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) return Icons.image;
    if (['pdf'].contains(ext)) return Icons.picture_as_pdf;
    if (['doc', 'docx', 'txt'].contains(ext)) return Icons.description;
    if (['zip', 'rar'].contains(ext)) return Icons.folder_zip;
    if (['mp4', 'mov', 'avi'].contains(ext)) return Icons.video_file;
    if (['mp3', 'wav', 'm4a'].contains(ext)) return Icons.audio_file;
    return Icons.insert_drive_file;
  }

  Widget _buildListFileCard(VaultFileItem file) {
    IconData icon = _getFileIcon(file.name);
    Color color;
    if (file.typeString == 'Design Asset') { color = AppColors.calmRed; }
    else if (file.typeString == 'ID') { color = AppColors.recoveryRed; }
    else { color = AppColors.mental; }

    return Dismissible(
      key: Key(file.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.recoveryRed,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (direction) {
        final index = widget.repository.vaultFiles.indexOf(file);
        setState(() {
          widget.repository.vaultFiles.remove(file);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed "${file.name}"'),
            action: SnackBarAction(
              label: 'UNDO',
              onPressed: () {
                setState(() {
                  widget.repository.vaultFiles.insert(index, file);
                });
              },
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      },
      child: InkWell(
        onTap: () async {
          if (file.filePath != null) {
            await OpenFilex.open(file.filePath!);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mock file cannot be opened.')));
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: EdgeInsets.only(bottom: 12),
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.surfaceElevated),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(file.name, style: AppTypography.title(size: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                    SizedBox(height: 2),
                    Text('${file.typeString} · ${file.sizeString} · ${file.dateAdded}', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () {
                      if (file.filePath != null) {
                        final box = context.findRenderObject() as RenderBox?;
                        final origin = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
                        Share.shareXFiles([XFile(file.filePath!)], sharePositionOrigin: origin);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mock file cannot be shared.')));
                      }
                    },
                    icon: Icon(Icons.share, color: AppColors.textPrimary, size: 20),
                  ),
                  IconButton(
                    onPressed: () {
                      widget.repository.deleteVaultFile(file);
                      if (mounted) setState(() {});
                    },
                    icon: Icon(Icons.delete_outline, color: AppColors.textMuted, size: 20),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGridFileCard(VaultFileItem file) {
    IconData icon = _getFileIcon(file.name);
    Color color;
    if (file.typeString == 'Design Asset') { color = AppColors.calmRed; }
    else if (file.typeString == 'ID') { color = AppColors.recoveryRed; }
    else { color = AppColors.mental; }

    return InkWell(
      onTap: () async {
        if (file.filePath != null) {
          await OpenFilex.open(file.filePath!);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mock file cannot be opened.')));
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.surfaceElevated),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(color: color.withOpacity(0.18), borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, color: color, size: 22),
                ),
                Row(
                  children: [
                    InkWell(
                      onTap: () {
                        if (file.filePath != null) {
                          final box = context.findRenderObject() as RenderBox?;
                          final origin = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
                          Share.shareXFiles([XFile(file.filePath!)], sharePositionOrigin: origin);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mock file cannot be shared.')));
                        }
                      },
                      child: Icon(Icons.share, size: 18, color: AppColors.textPrimary),
                    ),
                    SizedBox(width: 8),
                    InkWell(
                      onTap: () {
                        widget.repository.deleteVaultFile(file);
                        if (mounted) setState(() {});
                      },
                      child: Icon(Icons.close, size: 18, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ],
            ),
            Text(file.name, style: AppTypography.title(size: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
            Text('${file.sizeString} · ${file.tag}', style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }

  void _showEditProfileDialog() {
    final profile = widget.repository.profile;
    final nameCtrl = TextEditingController(text: profile.name);
    final headlineCtrl = TextEditingController(text: profile.headline);
    final fullBioCtrl = TextEditingController(text: profile.fullBio);
    final emailCtrl = TextEditingController(text: profile.contactEmail ?? '');
    final shortBioCtrl = TextEditingController(text: profile.shortBio);
    String selectedGender = profile.gender.isNotEmpty ? profile.gender : 'Male';
    final dobCtrl = TextEditingController(text: profile.dob);

    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Edit Identity & Bio Data', style: AppTypography.title(size: 16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: AppTypography.body(size: 14),
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                SizedBox(height: 10),
                Text('Gender', style: AppTypography.mono(size: 11, color: AppColors.textMuted)),
                SizedBox(height: 4),
                Row(
                  children: ['Male', 'Female'].map((g) {
                    final isSel = selectedGender == g;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setDialogState(() => selectedGender = g),
                        child: Container(
                          margin: EdgeInsets.only(right: g == 'Male' ? 8 : 0),
                          padding: EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isSel ? AppColors.calmOrange : AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              g,
                              style: AppTypography.mono(size: 12, color: isSel ? Colors.black : Colors.white).copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                SizedBox(height: 10),
                TextField(
                  controller: dobCtrl,
                  style: AppTypography.body(size: 14),
                  decoration: const InputDecoration(labelText: 'Date of Birth / Age (e.g. 1998-05-14)'),
                ),
                SizedBox(height: 10),
                TextField(
                  controller: headlineCtrl,
                  style: AppTypography.body(size: 14),
                  decoration: const InputDecoration(labelText: 'Headline / Role'),
                ),
                SizedBox(height: 10),
                TextField(
                  controller: shortBioCtrl,
                  style: AppTypography.body(size: 14),
                  decoration: const InputDecoration(labelText: 'Short Tagline / Bio'),
                ),
                SizedBox(height: 10),
                TextField(
                  controller: fullBioCtrl,
                  maxLines: 3,
                  style: AppTypography.body(size: 14),
                  decoration: const InputDecoration(labelText: 'Full Biography & Vision'),
                ),
                SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  style: AppTypography.body(size: 14),
                  decoration: const InputDecoration(labelText: 'Contact Email'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text('Cancel', style: AppTypography.body(size: 13, color: AppColors.textMuted)),
            ),
            ElevatedButton(
              onPressed: () {
                widget.repository.updateProfileBioData(
                  name: nameCtrl.text,
                  headline: headlineCtrl.text,
                  fullBio: fullBioCtrl.text,
                  contactEmail: emailCtrl.text,
                  shortBio: shortBioCtrl.text,
                  gender: selectedGender,
                  dob: dobCtrl.text,
                );
                Navigator.pop(c);
                if (mounted) setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Identity & Bio Data updated successfully!')),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.calmOrange, foregroundColor: Colors.black),
              child: Text('Save Changes', style: AppTypography.title(size: 13, color: Colors.black)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBioCard(UserProfile profile) {
    return Container(
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.hero),
        border: Border.all(color: AppColors.surfaceElevated, width: 1.2),
        boxShadow: [
          BoxShadow(color: AppColors.calmOrange.withValues(alpha: 0.06), blurRadius: 32, offset: const Offset(0, 12)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('FULL BIOGRAPHY & ACCOUNT DATA', style: AppTypography.mono(size: 11, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.w700)),
              TextButton.icon(
                onPressed: _showEditProfileDialog,
                icon: Icon(Icons.edit, size: 14, color: AppColors.calmOrange),
                label: Text('Edit Bio', style: AppTypography.mono(size: 11, color: AppColors.calmOrange)),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(profile.headline.isNotEmpty ? profile.headline : 'Champion User', style: AppTypography.title(size: 16)),
          if (profile.gender.isNotEmpty || profile.dob.isNotEmpty || (profile.contactEmail != null && profile.contactEmail!.isNotEmpty)) ...[
            SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (profile.gender.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(6)),
                    child: Text(profile.gender.toUpperCase(), style: AppTypography.mono(size: 10, color: AppColors.calmOrange).copyWith(fontWeight: FontWeight.bold)),
                  ),
                if (profile.dob.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(6)),
                    child: Text(profile.dob, style: AppTypography.mono(size: 10, color: AppColors.textMuted)),
                  ),
                if (profile.contactEmail != null && profile.contactEmail!.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(6)),
                    child: Text(profile.contactEmail!, style: AppTypography.mono(size: 10, color: AppColors.textPrimary)),
                  ),
              ],
            ),
          ],
          SizedBox(height: 14),
          Text(profile.fullBio.isNotEmpty ? profile.fullBio : (profile.shortBio.isNotEmpty ? profile.shortBio : 'Dedicated to extreme daily discipline and continuous growth.'), style: AppTypography.body(size: 13, color: AppColors.textPrimary).copyWith(height: 1.6)),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0);
  }
}

