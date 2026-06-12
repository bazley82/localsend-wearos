import 'dart:async';
import 'package:common/model/session_status.dart';
import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/pages/receive_page.dart';
import 'package:localsend_app/provider/selection/selected_receiving_files_provider.dart';
import 'package:localsend_app/util/device_type_ext.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

class WearReceivePage extends StatefulWidget {
  final ViewProvider<ReceivePageVm> vm;

  const WearReceivePage(this.vm, {super.key});

  @override
  State<WearReceivePage> createState() => _WearReceivePageState();
}

class _WearReceivePageState extends State<WearReceivePage> with Refena {
  @override
  Widget build(BuildContext context) {
    final vm = context.watch(widget.vm);

    if (vm.status == null && vm.message == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: SizedBox(),
      );
    }

    return ViewModelBuilder(
      provider: (ref) => widget.vm,
      onFirstFrame: (context, vm) {
        ref.notifier(selectedReceivingFilesProvider).setFiles(vm.files);
      },
      dispose: (ref) {
        ref.dispose(widget.vm);
      },
      builder: (context, vm) {
        final selectedFiles = context.watch(selectedReceivingFilesProvider);

        return PopScope(
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) {
              vm.onDecline();
            }
          },
          canPop: true,
          child: Scaffold(
            backgroundColor: Colors.black,
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 10),
                        // Device Icon
                        Icon(
                          vm.sender.deviceType.icon,
                          size: 28,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 4),
                        // Device Alias
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            vm.sender.alias,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        if (vm.sender.deviceModel != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            vm.sender.deviceModel!,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white54,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 10),
                        // Request Info or message
                        if (vm.message != null) ...[
                          Text(
                            vm.isLink ? t.receivePage.subTitleLink : t.receivePage.subTitleMessage,
                            style: const TextStyle(fontSize: 11, color: Colors.white70),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.all(6),
                            constraints: const BoxConstraints(maxHeight: 60),
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: SingleChildScrollView(
                              child: Text(
                                vm.message!,
                                style: const TextStyle(fontSize: 10, color: Colors.white),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              foregroundColor: Theme.of(context).colorScheme.onPrimary,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              minimumSize: const Size(80, 32),
                            ),
                            onPressed: () {
                              vm.onAccept();
                              context.pop();
                            },
                            child: Text(t.general.close, style: const TextStyle(fontSize: 11)),
                          ),
                        ] else if (vm.status == SessionStatus.canceledBySender) ...[
                          Text(
                            t.receivePage.canceled,
                            style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 11),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white24,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              minimumSize: const Size(80, 32),
                            ),
                            onPressed: () {
                              vm.onClose();
                              context.pop();
                            },
                            child: Text(t.general.close, style: const TextStyle(fontSize: 11)),
                          ),
                        ] else ...[
                          Text(
                            t.receivePage.subTitle(n: vm.files.length),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white70,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          // Accept/Decline Action buttons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Decline
                              GestureDetector(
                                onTap: () {
                                  vm.onDecline();
                                  context.pop();
                                },
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: Colors.red.withOpacity(0.15),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.red.withOpacity(0.8),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    color: Colors.red,
                                    size: 20,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 20),
                              // Accept
                              GestureDetector(
                                onTap: selectedFiles.isEmpty
                                    ? null
                                    : () {
                                        vm.onAccept();
                                      },
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: selectedFiles.isEmpty
                                        ? Colors.grey.withOpacity(0.1)
                                        : Colors.green.withOpacity(0.15),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selectedFiles.isEmpty
                                          ? Colors.grey.withOpacity(0.4)
                                          : Colors.green.withOpacity(0.8),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.check,
                                    color: selectedFiles.isEmpty ? Colors.grey : Colors.green,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
