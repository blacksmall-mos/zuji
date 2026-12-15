import 'package:flutter/material.dart';

import '../models/models.dart';

/// 预置数据（对应原型里写死的内容）。
abstract final class Seed {
  static const coverColors = <CoverColor>[
    CoverColor(id: 'navy', name: '藏青', hi: Color(0xFF1D3D5E), mid: Color(0xFF16324E), lo: Color(0xFF0E2338)),
    CoverColor(id: 'green', name: '墨绿', hi: Color(0xFF2A4A3A), mid: Color(0xFF1E3A2A), lo: Color(0xFF122419)),
    CoverColor(id: 'wine', name: '酒红', hi: Color(0xFF6E2C3C), mid: Color(0xFF5A1F2A), lo: Color(0xFF3A1218)),
    CoverColor(id: 'black', name: '玄黑', hi: Color(0xFF34343C), mid: Color(0xFF1A1A1E), lo: Color(0xFF0C0C0E)),
    CoverColor(id: 'brown', name: '深棕', hi: Color(0xFF5C3C28), mid: Color(0xFF4A2E1E), lo: Color(0xFF2E1A10)),
    CoverColor(id: 'purple', name: '墨紫', hi: Color(0xFF4C3A5A), mid: Color(0xFF3A2A4A), lo: Color(0xFF241930)),
  ];

  static const stamps = <Stamp>[
    Stamp(id: 'seed-stamp-1', updatedAtMs: 1776000000000, city: '杭州', year: 2026, month: 5, mark: StampMark.water, rot: -5, note: '雨后的苏堤没什么人，慢慢走了一下午。', checkinId: 'seed-checkin-1'),
    Stamp(id: 'seed-stamp-2', updatedAtMs: 1760000000000, city: '成都', year: 2025, month: 10, mark: StampMark.city, rot: 3, note: '雾还没散，火锅已经开了。'),
    Stamp(id: 'seed-stamp-3', updatedAtMs: 1748000000000, city: '北京', year: 2025, month: 6, mark: StampMark.city, rot: -2, note: '宫墙被晒得发暖，鸽子从广场飞过。'),
    Stamp(id: 'seed-stamp-4', updatedAtMs: 1740000000000, city: '大理', year: 2025, month: 3, mark: StampMark.mountain, rot: 4, note: '骑着小电驴环洱海，风很大，天很蓝。', checkinId: 'seed-checkin-2'),
    Stamp(id: 'seed-stamp-5', updatedAtMs: 1725000000000, city: '厦门', year: 2024, month: 9, mark: StampMark.sea, rot: -4, note: '海风里带着咸味，适合发呆。', checkinId: 'seed-checkin-3'),
    Stamp(id: 'seed-stamp-6', updatedAtMs: 1713000000000, city: '西安', year: 2024, month: 4, mark: StampMark.city, rot: 2, note: '在城墙上骑了一圈，风是干的。'),
  ];

  /// 城市 → 省份（用于「点亮 X 省」与省份标签）。
  static const provinceOf = <String, String>{
    '杭州': '浙江', '成都': '四川', '北京': '北京', '大理': '云南', '厦门': '福建', '西安': '陕西',
    '苏州': '江苏', '乌镇': '浙江', '丽江': '云南', '平遥': '山西', '凤凰': '湖南', '黄姚': '广西',
    '三亚': '海南', '青岛': '山东', '大连': '辽宁', '北海': '广西', '舟山': '浙江',
    '重庆': '重庆', '敦煌': '甘肃', '南京': '江苏', '婺源': '江西', '本溪': '辽宁', '喀纳斯': '新疆',
    '阿坝': '四川', '香山': '北京', '珠峰大本营': '西藏', '四川': '四川', '新疆': '新疆',
  };

  /// 城市 → 省份；省份表里没有的城市回退为城市名本身，
  /// 避免打卡陌生城市后「点亮省份」和主题徽章不增加。
  static String provinceFor(String city) {
    final c = city.trim();
    if (c.isEmpty) return '未知';
    return provinceOf[c] ?? c;
  }

  /// 集章目标与里程碑。
  static const goalCities = 18; // 集满 18 城
  static const coastalAt = 9; // 集满 9 城解锁「沿海线」
  static const coastalTitle = '沿海线';

  /// 成就徽章（解锁逻辑见 AppState.badgeProgress）。
  static const badges = <TravelBadge>[
    TravelBadge(
      id: 'first',
      title: '初行者',
      desc: '盖下第一枚旅行印章。',
      icon: Icons.flag_outlined,
      target: 1,
    ),
    TravelBadge(
      id: 'coastal',
      title: '沿海线',
      desc: '集满 9 座城，串起一条海岸线。',
      icon: Icons.waves,
      target: 9,
    ),
    TravelBadge(
      id: 'six_provinces',
      title: '六省灯',
      desc: '点亮 6 个省份的灯。',
      icon: Icons.lightbulb_outline,
      target: 6,
    ),
    TravelBadge(
      id: 'four_marks',
      title: '山水城海',
      desc: '集齐山 / 水 / 城 / 海四种基础章形。',
      icon: Icons.auto_awesome_outlined,
      target: 4,
    ),
    TravelBadge(
      id: 'foodie',
      title: '烟火食客',
      desc: '用「美食」章打卡一次。',
      icon: Icons.restaurant,
      target: 1,
    ),
    TravelBadge(
      id: 'snow',
      title: '雪山来客',
      desc: '用「雪山」章打卡一次。',
      icon: Icons.ac_unit,
      target: 1,
    ),
    TravelBadge(
      id: 'town',
      title: '古镇慢游',
      desc: '用「古镇」章打卡一次。',
      icon: Icons.home_work_outlined,
      target: 1,
    ),
    TravelBadge(
      id: 'five_peaks',
      title: '五岳',
      desc: '在 5 座不同的城市留下「山峰」章。',
      icon: Icons.terrain,
      target: 5,
    ),
    TravelBadge(
      id: 'streak',
      title: '连续打卡',
      desc: '连续 3 天盖下旅行印章。',
      icon: Icons.local_fire_department_outlined,
      target: 3,
    ),
    TravelBadge(
      id: 'year_traveler',
      title: '年度旅行家',
      desc: '今年打卡 5 座不同的城市。',
      icon: Icons.flight_takeoff,
      target: 5,
    ),
  ];

  /// 护照内页信息。
  static const holderName = '旅行者';
  static const passportNo = 'YJ-2024-0812';
  static const issuedAt = '2024.03';

  static const memories = <Memory>[
    Memory(
      id: 'seed-memory-1', updatedAtMs: 1776000000000,
      title: '杭州 · 西湖',
      tag: '城市漫步',
      meta: '2026 年 5 月 · 示例回忆',
      note: '雨后的苏堤没什么人，慢慢走了一下午。',
      icon: MemoryIcon.postcard,
      checkinId: 'seed-checkin-1',
    ),
    Memory(
      id: 'seed-memory-2', updatedAtMs: 1740000000000,
      title: '大理 · 苍山洱海',
      tag: '自然风光',
      meta: '2025 年 3 月 · 示例回忆',
      note: '骑着小电驴环洱海，风很大，天很蓝。',
      icon: MemoryIcon.mountain,
      checkinId: 'seed-checkin-2',
    ),
    Memory(
      id: 'seed-memory-3', updatedAtMs: 1725000000000,
      title: '厦门 · 鼓浪屿',
      tag: '海岛度假',
      meta: '2024 年 9 月 · 示例回忆',
      note: '海风里带着咸味，适合发呆。',
      icon: MemoryIcon.sea,
      checkinId: 'seed-checkin-3',
    ),
  ];

  static const themeCollections = <ThemeCollection>[
    ThemeCollection(
      id: 'seed-collection-1',
      title: '去看海',
      desc: '海风、沙滩和日落，把每一片海都收进图鉴。',
      places: ['三亚 · 亚龙湾', '青岛 · 栈桥', '大连 · 金石滩', '厦门 · 鼓浪屿', '北海 · 银滩', '舟山 · 东极岛'],
    ),
    ThemeCollection(
      id: 'seed-collection-2',
      title: '逛古镇',
      desc: '青石板路和旧屋檐，慢慢走才有味道。',
      places: ['苏州 · 周庄', '乌镇 · 西栅', '丽江 · 束河', '平遥 · 古城', '凤凰 · 古城', '黄姚 · 古镇'],
    ),
    ThemeCollection(
      id: 'seed-collection-3',
      title: '上雪山',
      desc: '登高望远，把雪山装进眼睛。',
      places: ['丽江 · 玉龙雪山', '阿坝 · 四姑娘山', '珠峰大本营', '四川 · 贡嘎'],
    ),
    ThemeCollection(
      id: 'seed-collection-4',
      title: '赏秋色',
      desc: '层林尽染，秋天的颜色最温柔。',
      places: ['北京 · 香山', '南京 · 栖霞山', '婺源 · 篁岭', '本溪 · 关门山', '新疆 · 喀纳斯'],
    ),
  ];

  static const wishlist = <WishItem>[
    WishItem(id: 'seed-wish-1', title: '苏州 · 拙政园', tag: '园林 · 古镇', desc: '江南园林的代表作，一步一景。'),
    WishItem(id: 'seed-wish-2', title: '重庆 · 洪崖洞', tag: '山城 · 夜景', desc: '现实版的千与千寻，夜景一绝。'),
    WishItem(id: 'seed-wish-3', title: '敦煌 · 莫高窟', tag: '历史 · 艺术', desc: '千年的壁画与风沙，一眼千年。'),
  ];

  /// 打卡页快捷地点。
  static const quickLocations = ['此刻', '苏州', '重庆', '敦煌'];

  /// 明信片插画渐变（浅色系，用于回忆/详情头图）。
  static const memoryGradients = <MemoryIcon, List<Color>>{
    MemoryIcon.postcard: [Color(0xFFD9D6CE), Color(0xFFA7A398)],
    MemoryIcon.mountain: [Color(0xFFDCE8EE), Color(0xFF9FBACB)],
    MemoryIcon.sea: [Color(0xFFD9E6EC), Color(0xFF8FB4CC)],
  };
}
