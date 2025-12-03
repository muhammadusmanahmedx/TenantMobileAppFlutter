import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/ticket_cache_service.dart';

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  final TicketCacheService _ticketCache = TicketCacheService();
  late List<Map<String, dynamic>> _tickets;
  VoidCallback? _ticketListener;
  final List<Map<String, dynamic>> _services = [
    {'label': 'Electrician', 'icon': Icons.electrical_services},
    {'label': 'Cleaning', 'icon': Icons.cleaning_services},
    {'label': 'Carpenter', 'icon': Icons.handyman},
    {'label': 'Internet', 'icon': Icons.wifi},
    {'label': 'Plumber', 'icon': Icons.plumbing}, 
    {'label': 'Laundry', 'icon': Icons.local_laundry_service},
    {'label': 'Security', 'icon': Icons.security},
    {'label': 'Transport', 'icon': Icons.directions_bus},
  ];

  int? _selectedService;
  final TextEditingController _detailsController = TextEditingController();
  @override
  void initState() {
    super.initState();
    _ticketCache.initialize();
    _tickets = List.from(_ticketCache.tickets);
    _ticketListener = () {
      if (!mounted) return;
      setState(() {
        _tickets = List.from(_ticketCache.tickets);
      });
    };
    _ticketCache.ticketsNotifier.addListener(_ticketListener!);
  }

  @override
  void dispose() {
    if (_ticketListener != null) {
      _ticketCache.ticketsNotifier.removeListener(_ticketListener!);
    }
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _generateTicket() async {
    if (_selectedService == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to generate tickets')),
      );
      return;
    }

    final now = DateTime.now();
    final ticketId = 'T${now.millisecondsSinceEpoch % 100000}';

    final ticket = {
      'service': _services[_selectedService!]['label'],
      'details': _detailsController.text,
      'id': ticketId,
      'generatedOn': now,
      'expectedBy': now.add(const Duration(days: 1)),
      'status': 'Pending',
      'responseDetails': '',
      'feedbackRating': 0,
      'feedback': '',
      'hasReviewed': false,
      'userId': user.uid, // Associate ticket with user
      'userEmail': user.email,
    };

    try {
      // Save ticket to Firestore
      await FirebaseFirestore.instance.collection('tickets').add(ticket);

      _detailsController.clear();
      setState(() => _selectedService = null);

      // Stream will automatically update the list

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ticket Generated Successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error generating ticket: $e')));
    }
  }

  void _showReviewDialog(int ticketIndex) {
    final TextEditingController feedbackController = TextEditingController();
    int rating = 0;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Leave a Review'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Rate your experience:',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        icon: Icon(
                          index < rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 32,
                        ),
                        onPressed: () {
                          setDialogState(() {
                            rating = index + 1;
                          });
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: feedbackController,
                    decoration: const InputDecoration(
                      labelText: 'Enter your feedback',
                      border: OutlineInputBorder(),
                      hintText: 'Share your experience...',
                    ),
                    maxLines: 4,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff003d5c),
                  ),
                  onPressed: () async {
                    if (rating > 0) {
                      final ticket = _tickets[ticketIndex];
                      final isDemo = ticket['isDemo'] ?? false;

                      // Update Firestore if not a demo ticket
                      if (!isDemo && ticket['docId'] != null) {
                        try {
                          await FirebaseFirestore.instance
                              .collection('tickets')
                              .doc(ticket['docId'])
                              .update({
                                'feedbackRating': rating,
                                'feedback': feedbackController.text,
                                'hasReviewed': true,
                              });
                        } catch (e) {
                          print('Error updating review: $e');
                        }
                      }

                      setState(() {
                        _tickets[ticketIndex]['feedbackRating'] = rating;
                        _tickets[ticketIndex]['feedback'] =
                            feedbackController.text;
                        _tickets[ticketIndex]['hasReviewed'] = true;
                      });
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Thank you for your review!'),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please provide a rating'),
                        ),
                      );
                    }
                  },
                  child: const Text('Submit Review'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Stack(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Image.network(
                'https://res.cloudinary.com/dshjm6hcx/image/upload/v1759626645/images-removebg-preview_1_diabat.png',
                height: 40,
              ),
            ),
            Align(
              alignment: Alignment.center,
              child: const Padding(
                padding: EdgeInsets.only(top: 8.0),
                child: Text(
                  'Choose the Service',
                  style: TextStyle(
                    color: Color(0xff003d5c),
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
              ),
            ),
          ],
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 150.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  const columns = 4;
                  const spacing = 12.0;
                  final availableWidth = constraints.maxWidth;
                  final itemWidth =
                      (availableWidth - (spacing * (columns - 1))) / columns;

                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: List.generate(_services.length, (i) {
                      final selected = _selectedService == i;
                      return SizedBox(
                        width: itemWidth,
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedService = i),
                          child: Container(
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0xff003d5c)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(color: Colors.black12, blurRadius: 6),
                              ],
                              border: Border.all(
                                color: selected
                                    ? const Color(0xff003d5c)
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 4,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  (_services[i]['icon'] is IconData &&
                                          _services[i]['icon'] != null)
                                      ? _services[i]['icon'] as IconData
                                      : Icons.miscellaneous_services,
                                  size: 32,
                                  color: selected
                                      ? Colors.white
                                      : const Color(0xff003d5c),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _services[i]['label'],
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : const Color(0xff003d5c),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _detailsController,
                decoration: InputDecoration(
                  hintText: 'Any further details..',
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 16,
                  ),
                ),
                maxLines: 1,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _generateTicket,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff003d5c),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Generate Ticket',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Generated Tickets',
                style: TextStyle(
                  color: Color(0xff003d5c),
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 12),
              if (_tickets.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Text(
                      'No tickets generated yet',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                )
              else
                ..._tickets
                    .asMap()
                    .entries
                    .map(
                      (entry) => _TicketCard(
                        ticket: entry.value,
                        ticketIndex: entry.key,
                        onReview: _showReviewDialog,
                      ),
                    )
                    .toList(),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  final Map<String, dynamic> ticket;
  final int ticketIndex;
  final Function(int) onReview;

  const _TicketCard({
    required this.ticket,
    required this.ticketIndex,
    required this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final bool isCompleted =
        ticket['status'] == 'Resolved' || ticket['status'] == 'Completed';
    final bool hasReviewed = ticket['hasReviewed'] ?? false;

    return GestureDetector(
      onTap: () {
        if (isCompleted && hasReviewed) {
          showModalBottomSheet(
            context: context,
            builder: (context) => Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Response Details',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ticket['responseDetails'] ??
                        'No response details available',
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Your Review',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: List.generate(5, (index) {
                      return Icon(
                        index < (ticket['feedbackRating'] ?? 0)
                            ? Icons.star
                            : Icons.star_border,
                        color: Colors.amber,
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  if (ticket['feedback'] != null &&
                      ticket['feedback'].isNotEmpty)
                    Text(ticket['feedback']),
                ],
              ),
            ),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ticket['service'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('ID: ${ticket['id']}'),
                      Text('Generated: ${ticket['generatedOn']}'),
                      if (ticket['status'] == 'Pending')
                        Text('Expected: ${ticket['expectedBy']}'),
                    ],
                  ),
                ),
                Icon(
                  ticket['status'] == 'Pending' ? Icons.timer : Icons.check,
                  color: ticket['status'] == 'Pending'
                      ? Colors.orange
                      : Colors.green,
                ),
              ],
            ),
            if (isCompleted && !hasReviewed) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => onReview(ticketIndex),
                  icon: const Icon(Icons.rate_review, size: 18),
                  label: const Text('Leave a Review'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff003d5c),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
            if (isCompleted && hasReviewed) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 16),
                  const SizedBox(width: 8),
                  const Text(
                    'Reviewed',
                    style: TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ...List.generate(5, (index) {
                    return Icon(
                      index < (ticket['feedbackRating'] ?? 0)
                          ? Icons.star
                          : Icons.star_border,
                      color: Colors.amber,
                      size: 16,
                    );
                  }),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
