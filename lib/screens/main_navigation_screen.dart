import 'package:flutter/material.dart';
import '../widgets/custom_bottom_nav.dart';
import 'home_screen.dart';
import 'reminders_screen.dart';
import 'habits_screen.dart';
import 'notes_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  bool _isDragging = false;
  double _dragStartX = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _navigateToPage(int index) {
    if (_currentIndex != index) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  // Handle edge swipe gestures
  void _onPanStart(DragStartDetails details) {
    _isDragging = true;
    _dragStartX = details.globalPosition.dx;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!_isDragging) return;

    final screenWidth = MediaQuery.of(context).size.width;
    final dragDistance = details.globalPosition.dx - _dragStartX;
    final dragPercentage = dragDistance / screenWidth;

    // Check if swipe started from edge (first 20% of screen width)
    final startedFromLeftEdge = _dragStartX < screenWidth * 0.2;
    final startedFromRightEdge = _dragStartX > screenWidth * 0.8;

    // Swipe right from left edge - go to previous page
    if (startedFromLeftEdge && dragPercentage > 0.15 && _currentIndex > 0) {
      _navigateToPage(_currentIndex - 1);
      _isDragging = false;
    }
    // Swipe left from right edge - go to next page
    else if (startedFromRightEdge &&
        dragPercentage < -0.15 &&
        _currentIndex < 3) {
      _navigateToPage(_currentIndex + 1);
      _isDragging = false;
    }
  }

  void _onPanEnd(DragEndDetails details) {
    _isDragging = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: GestureDetector(
        onPanStart: _onPanStart,
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        child: PageView(
          controller: _pageController,
          onPageChanged: _onPageChanged,
          physics: const NeverScrollableScrollPhysics(),
          children: const [
            HomeScreen(),
            RemindersScreen(),
            HabitsScreen(),
            NotesScreen(),
          ],
        ),
      ),
      bottomNavigationBar: CustomBottomNav(
        currentIndex: _currentIndex,
        onTap: _navigateToPage,
      ),
    );
  }
}
