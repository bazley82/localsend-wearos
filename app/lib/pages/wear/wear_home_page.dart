import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/tabs/receive_tab_vm.dart';
import 'package:localsend_app/provider/animation_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_app/widget/local_send_logo.dart';
import 'package:refena_flutter/refena_flutter.dart';

class WearHomePage extends StatefulWidget {
  const WearHomePage({super.key});

  @override
  State<WearHomePage> createState() => _WearHomePageState();
}

class _WearHomePageState extends State<WearHomePage> with Refena {
  bool _isStarting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndStartServer();
    });
  }

  Future<void> _checkAndStartServer() async {
    final serverState = ref.read(serverProvider);
    if (serverState == null) {
      setState(() {
        _isStarting = true;
      });
      try {
        await ref.notifier(serverProvider).startServerFromSettings();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to start server: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isStarting = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch(receiveTabVmProvider);
    final animations = context.ref.watch(animationProvider);
    final isOffline = vm.serverState == null;

    return Scaffold(
      backgroundColor: Colors.black, // OLED black for battery efficiency
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo with a subtle pulse/glow background
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Theme.of(context).colorScheme.primary.withOpacity(0.15),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: const SizedBox(
                  width: 50,
                  height: 50,
                  child: LocalSendLogo(withText: false),
                ),
              ),
              const SizedBox(height: 6),
              // App Title
              Text(
                t.appName,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              // Watch Alias
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  vm.serverState?.alias ?? vm.aliasSettings,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              // IP Addresses
              Text(
                isOffline
                    ? t.general.offline
                    : vm.localIps.isNotEmpty
                        ? vm.localIps.first
                        : '-',
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              // Glowing Interactive "Ready" Badge
              GestureDetector(
                onTap: _isStarting ? null : _checkAndStartServer,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: !isOffline
                          ? Theme.of(context).colorScheme.primary.withOpacity(0.4)
                          : Colors.red.withOpacity(0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: _isStarting
                              ? Colors.orange
                              : (!isOffline ? Colors.green : Colors.red),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _isStarting
                                  ? Colors.orange
                                  : (!isOffline ? Colors.green : Colors.red),
                              blurRadius: 4,
                              spreadRadius: 1,
                            )
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _isStarting
                            ? "Starting..."
                            : (!isOffline ? "Ready to Receive" : "Offline (Tap to start)"),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
