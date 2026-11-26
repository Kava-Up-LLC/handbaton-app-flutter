/// What can go wrong, in the words the screens need.
enum FailureKind { noConnection, badInput, notFound, notMember, ownHandoff, alreadyReceived, alreadyClosed, unexpected }

class AppFailure implements Exception {
  const AppFailure(this.kind, [this.cause, this.data = const {}]);

  /// Maps the `error` a Cloud Code function answers with. [data] is the whole answer: ALREADY_RECEIVED
  /// says who and when, ALREADY_CLOSED carries the item.
  factory AppFailure.fromCode(String? code, [Map<String, dynamic> data = const {}]) => switch (code) {
    'BAD_INPUT' => AppFailure(FailureKind.badInput, code, data),
    'NOT_FOUND' => AppFailure(FailureKind.notFound, code, data),
    'NOT_MEMBER' => AppFailure(FailureKind.notMember, code, data),
    'OWN_HANDOFF' => AppFailure(FailureKind.ownHandoff, code, data),
    'ALREADY_RECEIVED' => AppFailure(FailureKind.alreadyReceived, code, data),
    'ALREADY_CLOSED' => AppFailure(FailureKind.alreadyClosed, code, data),
    _ => AppFailure(FailureKind.unexpected, code, data),
  };

  final FailureKind kind;
  final Object? cause;
  final Map<String, dynamic> data;

  bool get isNoConnection => kind == FailureKind.noConnection;

  /// The title of the alert banner.
  String get title => switch (kind) {
    FailureKind.noConnection => 'No connection',
    FailureKind.badInput => 'Check what you wrote',
    FailureKind.notFound => 'Not there any more',
    FailureKind.notMember => 'Not in this business',
    FailureKind.ownHandoff => 'This is your handoff',
    FailureKind.alreadyReceived => 'Already received',
    FailureKind.alreadyClosed => 'Already closed',
    FailureKind.unexpected => 'Something went wrong',
  };

  /// The line under the title.
  String get message => switch (kind) {
    FailureKind.noConnection => 'Handoffs need internet to send and confirm.',
    FailureKind.badInput => 'Nothing was saved.',
    FailureKind.notFound => 'Someone may have changed it. Try again.',
    FailureKind.notMember => 'Join the business again with its code.',
    FailureKind.ownHandoff => 'The next person confirms it.',
    FailureKind.alreadyReceived => 'Someone else confirmed it first.',
    FailureKind.alreadyClosed => 'Someone else closed it first.',
    FailureKind.unexpected => 'Try again in a moment.',
  };

  @override
  String toString() => 'AppFailure($kind, $cause)';
}
