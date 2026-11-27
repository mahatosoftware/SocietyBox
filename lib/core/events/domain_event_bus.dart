import 'dart:async';

/// Base class for all cross-module domain events.
abstract class DomainEvent {
  const DomainEvent({required this.societyId, required this.occurredAt});

  final String societyId;
  final DateTime occurredAt;
}

/// Published by Group Buy when a purchase order is completed and reconciled.
class PurchaseCompletedEvent extends DomainEvent {
  const PurchaseCompletedEvent({
    required super.societyId,
    required super.occurredAt,
    required this.campaignId,
    required this.purchaseOrderId,
    required this.title,
    required this.actualAmount,
    required this.items,
  });

  final String campaignId;
  final String purchaseOrderId;
  final String title;
  final double actualAmount;
  final List<PurchasedAssetItem> items;
}

class PurchasedAssetItem {
  const PurchasedAssetItem({
    required this.name,
    required this.quantity,
    required this.unitCost,
  });

  final String name;
  final int quantity;
  final double unitCost;
}

/// Published when society module settings are updated.
class ModuleConfigUpdatedEvent extends DomainEvent {
  const ModuleConfigUpdatedEvent({
    required super.societyId,
    required super.occurredAt,
  });
}

/// Decoupled broadcast event bus preventing direct imports between modules.
class DomainEventBus {
  final _controller = StreamController<DomainEvent>.broadcast();

  void publish(DomainEvent event) {
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }

  Stream<T> on<T extends DomainEvent>() {
    return _controller.stream.where((event) => event is T).cast<T>();
  }

  void dispose() {
    _controller.close();
  }
}
