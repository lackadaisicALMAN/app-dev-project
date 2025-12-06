// import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
// import 'package:flutter/material.dart';
// import '../models/order.dart';

// class OrderProvider with ChangeNotifier {
//   final _firestore = firestore.FirebaseFirestore.instance;

//   List<Order> _orders = [];
//   List<Order> get orders => _orders;

//   // 🔽 ADD THIS METHOD
//   Future<void> addOrder(Order order) async {
//     // If you want Firestore to generate the id:
//     final docRef = _firestore.collection('orders').doc(order.id.isEmpty ? null : order.id);

//     final orderWithId = order.id.isEmpty
//         ? Order(
//             id: docRef.id,
//             userId: order.userId,
//             items: order.items,
//             totalAmount: order.totalAmount,
//             status: order.status,
//             createdAt: order.createdAt,
//             paymentMethod: order.paymentMethod,
//             shippingAddress: order.shippingAddress,
//           )
//         : order;

//     await docRef.set(orderWithId.toMap());

//     _orders.add(orderWithId);
//     notifyListeners();
//   }
// }


// class OrderProvider extends ChangeNotifier {
//   List<Order> _orders = [];
//   final  _firestore = firestore.FirebaseFirestore.instance;

//   List<Order> get orders => _orders;



//   /// SAVE ORDER TO FIRESTORE
//   Future<void> saveOrderToFirestore(Order order) async
//   {

//   //   await _firestore.collection("orders").doc(order.id).set(order.toMap());
//   //   _orders.add(order);
//   //   notifyListeners();
    

//     final snapshot = await _firestore
//     .collection('orders')
//     .orderBy('createdAt', descending: true)
//     .get();

// _orders = snapshot.docs
//     .map((doc) => Order.fromMap(doc.data() as Map<String, dynamic>))
//     .toList();


// _orders = snapshot.docs.map((doc) => Order.fromMap(doc.data())).toList();

//   }

//   /// LOAD ALL ORDERS FOR ADMIN
//   Future<void> fetchAllOrders() async {
//     final snapshot = await _firestore
//         .collection("orders")
//         .orderBy("orderDate", descending: true)
//         .get();

//     _orders.clear();
//     _orders.addAll(
//       snapshot.docs.map((doc) => Order.fromMap(doc.data())).toList(),
//     );

//     notifyListeners();
//   }

//   /// LOAD USER-SPECIFIC ORDERS
//   Future<void> fetchUserOrders(String userId) async {
//     final snapshot = await _firestore
//         .collection("orders")
//         .where("userId", isEqualTo: userId)
//         .orderBy("orderDate", descending: true)
//         .get();

//     _orders.clear();
//     _orders.addAll(
//       snapshot.docs.map((doc) => Order.fromMap(doc.data())).toList(),
//     );

//     notifyListeners();
//   }

//   // ---------------- ANALYTICS GETTERS ----------------

//   /// NEWEST ORDERS FIRST
//   List<Order> get ordersByDate {
//     final data = [..._orders];
//     data.sort((a, b) => b.orderDate.compareTo(a.orderDate));
//     return data;
//   }

//   /// Total Orders Count
//   int get totalOrders => _orders.length;

//   /// Total Revenue (only delivered & shipped)
//   double get totalRevenue {
//     return _orders.fold(0, (sum, order) {
//       if (order.status != OrderStatus.cancelled) {
//         return sum + order.totalAmount;
//       }
//       return sum;
//     });
//   }

//   /// Count Pending Orders
//   int get pendingOrdersCount =>
//       _orders.where((o) => o.status == OrderStatus.pending).length;

//   /// Get Orders Based On Status
//   List<Order> getOrdersByStatus(OrderStatus status) {
//     return _orders.where((order) => order.status == status).toList();
//   }

//   /// Get last N orders
//   List<Order> getRecentOrders({int count = 5}) {
//     final sorted = ordersByDate;
//     return sorted.take(count).toList();
//   }

//   /// Update Order Status
//   Future<void> updateOrderStatus(String orderId, OrderStatus newStatus) async {
//     final index = _orders.indexWhere((order) => order.id == orderId);
//     if (index < 0) return;

//     final order = _orders[index];

//     final updated = order.copyWith(status: newStatus);

//     // Update Firestore
//     await _firestore.collection("orders").doc(orderId).update({
//       "status": newStatus.name,
//     });

//     // Update local state
//     _orders[index] = updated;

//     notifyListeners();
//   }
// }











import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:flutter/foundation.dart';

import '../models/order.dart';

class OrderProvider extends ChangeNotifier {
  final _firestore = firestore.FirebaseFirestore.instance;

  List<Order> _orders = [];
  List<Order> get orders => _orders;

  /// SAVE + ADD TO LOCAL STATE
  Future<void> addOrder(Order order) async {
    try {
      final collection = _firestore.collection('orders');

      // If id is empty, let Firestore generate one
      final docRef =
          order.id.isEmpty ? collection.doc() : collection.doc(order.id);

      final orderWithId =
          order.id.isEmpty ? order.copyWith(id: docRef.id) : order;

      await docRef.set(orderWithId.toMap());

      _orders.add(orderWithId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding order to Firestore: $e');
      rethrow; // Re-throw so checkout page can handle it
    }
  }

  /// (Optional) old name used in some places
  Future<void> saveOrderToFirestore(Order order) async {
    await addOrder(order);
  }

  /// LOAD ALL ORDERS FOR ADMIN
  Future<void> fetchAllOrders() async {
    final snapshot = await _firestore
        .collection('orders')
        .orderBy('orderDate', descending: true)
        .get();

    _orders = snapshot.docs
        .map((doc) => Order.fromMap(doc.data())) //  as Map<String, dynamic>
        .toList();

    notifyListeners();
  }

  /// LOAD USER-SPECIFIC ORDERS
  Future<void> fetchUserOrders(String userId) async {
    final snapshot = await _firestore
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .orderBy('orderDate', descending: true)
        .get();

    _orders = snapshot.docs
        .map((doc) => Order.fromMap(doc.data())) //  as Map<String, dynamic>
        .toList();

    notifyListeners();
  }

  // ---------------- ANALYTICS GETTERS ----------------

  /// NEWEST ORDERS FIRST
  List<Order> get ordersByDate {
    final data = [..._orders];
    data.sort((a, b) => b.orderDate.compareTo(a.orderDate));
    return data;
  }

  /// Total Orders Count
  int get totalOrders => _orders.length;

  /// Total Revenue (only non-cancelled)
  double get totalRevenue {
    return _orders.fold(0, (sum, order) {
      if (order.status != OrderStatus.cancelled) {
        return sum + order.totalAmount;
      }
      return sum;
    });
  }

  /// Count Pending Orders
  int get pendingOrdersCount =>
      _orders.where((o) => o.status == OrderStatus.pending).length;

  /// Get Orders Based On Status
  List<Order> getOrdersByStatus(OrderStatus status) {
    return _orders.where((order) => order.status == status).toList();
  }

  /// Get last N orders
  List<Order> getRecentOrders({int count = 5}) {
    final sorted = ordersByDate;
    return sorted.take(count).toList();
  }

  /// Update Order Status (used by Admin)
  Future<void> updateOrderStatus(
      String orderId, OrderStatus newStatus) async {
    final index = _orders.indexWhere((order) => order.id == orderId);
    if (index < 0) return;

    final order = _orders[index];
    final updated = order.copyWith(status: newStatus);

    // Update Firestore
    await _firestore.collection('orders').doc(orderId).update({
      'status': newStatus.name,
    });

    // Update local state
    _orders[index] = updated;

    notifyListeners();
  }
}
