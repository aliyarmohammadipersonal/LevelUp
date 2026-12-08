import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'weight_shortcut.dart';

/// A polished dashboard mockup for the next product milestone.
/// Values on this screen are illustrative; the feature tabs remain backed by
/// the existing local database and can be wired into a unified dashboard later.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            _TopBar(onProfileTap: () => _showProfile(context)),
            const SizedBox(height: 25),
            const Text(
              'یک قدم بهتر از دیروز ✨',
              style: TextStyle(fontSize: 13, color: Color(0xFF7A8699), fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 5),
            const Text(
              'سلام، قهرمان!',
              style: TextStyle(fontSize: 27, height: 1.3, fontWeight: FontWeight.w800, color: AppColors.dark),
            ),
            const SizedBox(height: 18),
            const _DailyProgressCard(),
            const SizedBox(height: 24),
            const _SectionHeading(title: 'نمای کلی امروز', subtitle: 'چهار هدف کوچک، یک روز عالی'),
            const SizedBox(height: 13),
            const Row(
              children: [
                Expanded(child: _SummaryCard(icon: Icons.timer_outlined, title: 'فستینگ', value: '۱۲:۴۰', caption: 'از ۱۶ ساعت', color: Color(0xFF5378F6), progress: .79)),
                SizedBox(width: 12),
                Expanded(child: _SummaryCard(icon: Icons.local_fire_department_outlined, title: 'عادت‌ها', value: '۳ از ۵', caption: 'عادت تکمیل‌شده', color: Color(0xFFFF9F43), progress: .60)),
              ],
            ),
            const SizedBox(height: 12),
            const Row(
              children: [
                Expanded(child: _SummaryCard(icon: Icons.fitness_center, title: 'تمرین', value: '۳۰ دقیقه', caption: 'تمرین قدرتی', color: Color(0xFF21B88A), progress: .65)),
                SizedBox(width: 12),
                Expanded(child: _SummaryCard(icon: Icons.restaurant_outlined, title: 'تغذیه', value: '۱٬۲۸۰', caption: 'از ۲٬۰۰۰ کالری', color: Color(0xFFEB6A9A), progress: .64)),
              ],
            ),
            const SizedBox(height: 24),
            const _SectionHeading(title: 'برنامه‌ی امروز', subtitle: 'با ریتم خودت پیش برو'),
            const SizedBox(height: 13),
            const _ScheduleCard(),
            const SizedBox(height: 12),
            const WeightShortcut(),
            const SizedBox(height: 20),
            const _MotivationCard(),
          ],
        ),
      ),
    );
  }

  void _showProfile(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => const SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('پروفایل', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              Text('تنظیمات پروفایل و هدف‌های شخصی در نسخه‌ی بعدی اضافه می‌شود.', style: TextStyle(color: Color(0xFF718096))),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final VoidCallback onProfileTap;
  const _TopBar({required this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(14)),
          child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 27),
        ),
        const SizedBox(width: 10),
        const Text('Level', style: TextStyle(color: AppColors.dark, fontSize: 20, fontWeight: FontWeight.w800)),
        const Text('Up', style: TextStyle(color: AppColors.primary, fontSize: 20, fontWeight: FontWeight.w800)),
        const Spacer(),
        IconButton(
          onPressed: () {},
          tooltip: 'اعلان‌ها',
          style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF526176)),
          icon: const Icon(Icons.notifications_none_rounded),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onProfileTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(color: const Color(0xFFE8EEFF), borderRadius: BorderRadius.circular(15)),
            child: const Icon(Icons.person_outline_rounded, color: AppColors.primary),
          ),
        ),
      ],
    );
  }
}

class _DailyProgressCard extends StatelessWidget {
  const _DailyProgressCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF3269E8), Color(0xFF6497FF)], begin: Alignment.topRight, end: Alignment.bottomLeft),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0x263B82F6), blurRadius: 22, offset: Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('دوشنبه، ۲۱ خرداد', style: TextStyle(color: Color(0xFFDCE8FF), fontSize: 12)),
                    SizedBox(height: 8),
                    Text('امروز عالی پیش رفتی!', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              SizedBox(
                width: 62,
                height: 62,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const CircularProgressIndicator(value: .72, strokeWidth: 5, backgroundColor: Color(0x55FFFFFF), valueColor: AlwaysStoppedAnimation(Colors.white)),
                    const Text('۷۲٪', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: const LinearProgressIndicator(value: .72, minHeight: 7, backgroundColor: Color(0x45FFFFFF), valueColor: AlwaysStoppedAnimation(Colors.white)),
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Text('۳ هدف از ۴ هدف انجام شده', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
              Spacer(),
              Icon(Icons.arrow_back_rounded, size: 17, color: Colors.white),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SectionHeading({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.dark)),
              const SizedBox(height: 3),
              Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF8994A5))),
            ],
          ),
        ),
        TextButton(onPressed: () {}, child: const Text('مشاهده همه', style: TextStyle(fontSize: 11))),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String caption;
  final Color color;
  final double progress;

  const _SummaryCard({required this.icon, required this.title, required this.value, required this.caption, required this.color, required this.progress});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFF0F2F6))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 34, height: 34, decoration: BoxDecoration(color: color.withValues(alpha: .11), borderRadius: BorderRadius.circular(11)), child: Icon(icon, size: 19, color: color)),
              const Spacer(),
              Icon(Icons.more_horiz, size: 19, color: Colors.blueGrey.shade200),
            ],
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontSize: 12, color: Color(0xFF758196), fontWeight: FontWeight.w500)),
          const SizedBox(height: 5),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 19, color: AppColors.dark, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Color(0xFF9AA4B3))),
          const SizedBox(height: 11),
          ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: progress, minHeight: 4, backgroundColor: color.withValues(alpha: .12), valueColor: AlwaysStoppedAnimation(color))),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFF0F2F6))),
      child: Column(
        children: [
          _ScheduleRow(time: '۰۸:۰۰', title: 'شروع بازه‌ی فستینگ', subtitle: 'پروتکل ۱۶:۸', icon: Icons.bedtime_outlined, tint: const Color(0xFFECEFFF), color: const Color(0xFF6977E8), done: true),
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: Color(0xFFF0F2F6))),
          _ScheduleRow(time: '۱۷:۳۰', title: 'تمرین قدرتی', subtitle: 'بالاتنه • ۳۰ دقیقه', icon: Icons.fitness_center, tint: const Color(0xFFE4F7F0), color: const Color(0xFF21A981)),
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: Color(0xFFF0F2F6))),
          _ScheduleRow(time: '۲۰:۰۰', title: 'ثبت شام', subtitle: 'یادت نره وعده‌ات رو ثبت کنی', icon: Icons.restaurant_outlined, tint: const Color(0xFFFFEDF3), color: const Color(0xFFE56A96)),
        ],
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  final String time;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final Color color;
  final bool done;

  const _ScheduleRow({required this.time, required this.title, required this.subtitle, required this.icon, required this.tint, required this.color, this.done = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 45, child: Text(time, style: const TextStyle(color: Color(0xFF8E99A9), fontSize: 10, fontWeight: FontWeight.w600))),
        const SizedBox(width: 10),
        Container(width: 39, height: 39, decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(13)), child: Icon(icon, size: 19, color: color)),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.dark)), const SizedBox(height: 3), Text(subtitle, style: const TextStyle(fontSize: 10, color: Color(0xFF929CAB)))])),
        if (done) const Icon(Icons.check_circle_rounded, size: 19, color: AppColors.success) else Icon(Icons.chevron_left_rounded, color: Colors.blueGrey.shade200),
      ],
    );
  }
}

class _MotivationCard extends StatelessWidget {
  const _MotivationCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFFFF7E8), borderRadius: BorderRadius.circular(18)),
      child: const Row(
        children: [
          Icon(Icons.wb_sunny_outlined, color: Color(0xFFE9A332), size: 24),
          SizedBox(width: 12),
          Expanded(child: Text('«پیشرفت‌های کوچک، در طول زمان به نتایج بزرگ تبدیل می‌شوند.»', style: TextStyle(color: Color(0xFF7A684A), fontSize: 11, height: 1.7, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}
