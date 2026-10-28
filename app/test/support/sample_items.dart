import 'package:yixia/domain/vault_item.dart';

// Fictional test fixtures only; this file is not shipped in the application.
final List<VaultItem> sampleItems = [
  const VaultItem(
    id: '00000000000000000000000000000001',
    title: 'Figma · 设计空间',
    kind: ItemKind.account,
    fields: {
      '账号': 'designer@example.invalid',
      '密码': 'DEMO-ONLY-NOT-A-SECRET',
      '网站': 'figma.example.invalid',
      '备注': '个人设计项目与灵感收藏',
    },
    tags: ['工作', '设计'],
    favorite: true,
    updated: '2026-01-02T12:00:00.000Z',
    createdAt: '2026-01-01T12:00:00.000Z',
  ),
  const VaultItem(
    id: '00000000000000000000000000000002',
    title: '日常储蓄卡',
    kind: ItemKind.finance,
    fields: {'持有人': '演示用户', '卡号': 'DEMO-CARD-0000', '银行': '虚构示例银行'},
    tags: ['生活'],
    updated: '2026-01-02T12:00:00.000Z',
    createdAt: '2026-01-01T12:00:00.000Z',
  ),
  const VaultItem(
    id: '00000000000000000000000000000003',
    title: '家里的 Wi-Fi',
    kind: ItemKind.device,
    fields: {
      '网络名称': 'Yixia-Demo',
      '密码': 'DEMO-WIFI-ONLY',
      '设备编号': 'DEMO-ROUTER',
    },
    tags: ['家庭'],
    favorite: true,
    updated: '2026-01-02T12:00:00.000Z',
    createdAt: '2026-01-01T12:00:00.000Z',
  ),
  const VaultItem(
    id: '00000000000000000000000000000004',
    title: '旅行证件',
    kind: ItemKind.identity,
    fields: {'姓名': '演示用户', '证件号码': 'DEMO-DOCUMENT', '有效期': '仅为界面样例'},
    tags: ['旅行'],
    updated: '2026-01-02T12:00:00.000Z',
    createdAt: '2026-01-01T12:00:00.000Z',
  ),
  const VaultItem(
    id: '00000000000000000000000000000005',
    title: '那些值得记住的小事',
    kind: ItemKind.note,
    fields: {'内容': '周末去看展，记得带上相机。'},
    tags: ['生活', '灵感'],
    updated: '2026-01-02T12:00:00.000Z',
    createdAt: '2026-01-01T12:00:00.000Z',
  ),
];
