import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/santri.dart';

class CompactStudentCarousel extends StatefulWidget {
  final List<Student> students;
  final Student? activeStudent;
  final ValueChanged<Student> onSelect;
  final VoidCallback onOpenDetail;
  final bool autoSlideEnabled;

  const CompactStudentCarousel({
    super.key,
    required this.students,
    required this.activeStudent,
    required this.onSelect,
    required this.onOpenDetail,
    this.autoSlideEnabled = true,
  });

  @override
  State<CompactStudentCarousel> createState() => _CompactStudentCarouselState();
}

class _CompactStudentCarouselState extends State<CompactStudentCarousel> {
  PageController? _pageController;
  Timer? _autoSlideTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _syncPageState();
    _startAutoSlide();
  }

  @override
  void didUpdateWidget(covariant CompactStudentCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.students.length != widget.students.length ||
        oldWidget.activeStudent?.id != widget.activeStudent?.id) {
      _syncPageState();
      _startAutoSlide();
    } else if (oldWidget.autoSlideEnabled != widget.autoSlideEnabled) {
      _startAutoSlide();
    }
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController?.dispose();
    super.dispose();
  }

  void _syncPageState() {
    final activeIdx = widget.activeStudent != null
        ? widget.students.indexWhere((s) => s.id == widget.activeStudent!.id)
        : 0;
    final targetIdx = activeIdx >= 0 ? activeIdx : 0;

    if (widget.students.length > 1) {
      _pageController ??= PageController(
        viewportFraction: 0.90,
        initialPage: targetIdx,
      );
      if (_currentPage != targetIdx) {
        _currentPage = targetIdx;
        if (_pageController!.hasClients) {
          _pageController!.jumpToPage(targetIdx);
        }
      }
    } else {
      _currentPage = 0;
    }
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    if (!widget.autoSlideEnabled || widget.students.length <= 1) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted ||
          _pageController == null ||
          !_pageController!.hasClients ||
          widget.students.length <= 1) {
        return;
      }
      final nextPage = (_currentPage + 1) % widget.students.length;
      _pageController!.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.students.isEmpty) {
      return const SizedBox.shrink();
    }

    if (widget.students.length == 1) {
      final student = widget.students.first;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          height: 82,
          child: _StudentLandscapeCard(
            student: student,
            isActive: true,
            onTap: () {
              widget.onSelect(student);
              widget.onOpenDetail();
            },
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 82,
          child: PageView.builder(
            controller: _pageController,
            padEnds: false,
            itemCount: widget.students.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
              _startAutoSlide();
            },
            itemBuilder: (context, index) {
              final student = widget.students[index];
              final leftPad = index == 0 ? 20.0 : 10.0;
              final rightPad = index == widget.students.length - 1 ? 20.0 : 0.0;

              return Padding(
                padding: EdgeInsets.only(left: leftPad, right: rightPad),
                child: _StudentLandscapeCard(
                  student: student,
                  isActive: index == _currentPage,
                  onTap: () {
                    widget.onSelect(student);
                    widget.onOpenDetail();
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.students.length, (index) {
            final isActive = index == _currentPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 16 : 6,
              height: 5,
              decoration: BoxDecoration(
                color: isActive ? AppTheme.emerald600 : AppTheme.slate200,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _StudentLandscapeCard extends StatelessWidget {
  final Student student;
  final bool isActive;
  final VoidCallback onTap;

  const _StudentLandscapeCard({
    required this.student,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final photoUrl = student.photoUrl;
    final initial = student.fullName.isNotEmpty
        ? student.fullName[0].toUpperCase()
        : 'S';
    final metaParts = [
      if (student.className.isNotEmpty) student.className,
      if (student.hostelName != null && student.hostelName!.isNotEmpty)
        student.hostelName!,
    ];
    final metaText = metaParts.isNotEmpty ? metaParts.join(' • ') : 'Santri Mukim';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive
                  ? AppTheme.emerald500.withValues(alpha: 0.45)
                  : AppTheme.slate200,
              width: isActive ? 1.1 : 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.emerald50,
                  border: Border.all(color: AppTheme.emerald100, width: 1.5),
                ),
                child: ClipOval(
                  child: photoUrl != null
                      ? Image.network(
                          photoUrl,
                          width: 54,
                          height: 54,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorBuilder: (_, _, _) => Center(
                            child: Text(
                              initial,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.emerald700,
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            initial,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.emerald700,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            student.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.slate900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.emerald50,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            student.statusLabel,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.emerald700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'NIS: ${student.nis}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.slate500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      metaText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.emerald700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppTheme.slate400,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
