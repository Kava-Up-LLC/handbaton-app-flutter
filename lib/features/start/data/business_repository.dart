import '../../../core/appambit/cloud_service.dart';
import '../../../core/local_store.dart';
import '../../../core/role.dart';

/// The business card on Join: "Corner Café · Created by Marta · 5 people".
class BusinessPeek {
  const BusinessPeek({required this.name, required this.createdBy, required this.members});

  final String name;
  final String? createdBy;
  final int members;
}

/// A member as everyone sees them: name and role.
typedef Member = ({String name, Role role});

/// What the header needs: name, code, me, the team.
class BusinessInfo {
  const BusinessInfo({
    required this.id,
    required this.name,
    required this.code,
    required this.myName,
    required this.myRole,
    required this.members,
  });

  final String id;
  final String name;
  final String code;
  final String myName;
  final Role myRole;
  final List<Member> members;
}

/// The `business` Cloud Code function: create, peek, join, get.
class BusinessRepository {
  BusinessRepository({required this.cloud, required this.store, required this.platform});

  final CloudService cloud;
  final LocalStore store;

  /// 'ios' / 'android': the cloud pushes each phone through the AppAmbit app of its platform.
  final String platform;

  Future<({String businessId, String code})> create({
    required String name,
    required String myName,
    required Role role,
  }) async {
    final r = await cloud.call('business', {
      'device_id': store.deviceId,
      'action': 'create',
      'name': name,
      'my_name': myName,
      'role': role.key,
      'platform': platform,
    });
    return (businessId: r['business_id'] as String, code: r['code'] as String);
  }

  Future<BusinessPeek> peek(String code) async {
    final r = await cloud.call('business', {'device_id': store.deviceId, 'action': 'peek', 'code': code});
    return BusinessPeek(
      name: r['name'] as String,
      createdBy: r['created_by_name'] as String?,
      members: (r['members'] as num?)?.toInt() ?? 0,
    );
  }

  Future<String> join({required String code, required String myName, required Role role}) async {
    final r = await cloud.call('business', {
      'device_id': store.deviceId,
      'action': 'join',
      'code': code,
      'my_name': myName,
      'role': role.key,
      'platform': platform,
    });
    return r['business_id'] as String;
  }

  /// Also saves this phone's AppAmbit consumer id in the cloud, so pushes reach it.
  Future<BusinessInfo> get(String businessId) async {
    final r = await cloud.call('business', {
      'device_id': store.deviceId,
      'action': 'get',
      'business_id': businessId,
      'platform': platform,
    });
    final b = Map<String, dynamic>.from(r['business'] as Map);
    final me = Map<String, dynamic>.from(r['me'] as Map);
    return BusinessInfo(
      id: b['id'] as String,
      name: b['name'] as String,
      code: b['code'] as String,
      myName: me['name'] as String,
      myRole: Role.parse(me['role'] as String?),
      members: [
        for (final m in r['members'] as List)
          (name: (m as Map)['name'] as String, role: Role.parse(m['role'] as String?)),
      ],
    );
  }
}
