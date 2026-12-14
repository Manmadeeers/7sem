import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import '../bloc/messaging_bloc.dart';
import '../bloc/presence_bloc.dart';
import '../bloc/shop_bloc.dart';
import '../data/presence_repository.dart';
import '../theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state as AuthAuthenticated;
    final shop = context.watch<ShopBloc>().state as ShopLoadSuccess;
    final presenceState = context.watch<PresenceBloc>().state;
    final messagingState = context.watch<MessagingBloc>().state;
    final presence = presenceState is PresenceLoadSuccess
        ? presenceState.presence
        : null;
    final token = messagingState is MessagingLoadSuccess
        ? messagingState.token
        : null;
    final messagingText = switch (messagingState) {
      MessagingInitial() ||
      MessagingLoadInProgress() => 'Registering with Firebase Messaging…',
      MessagingLoadFailure(:final message) => 'Registration failed: $message',
      MessagingLoadSuccess(token: null) =>
        'Registration timed out. Check the network and try again.',
      MessagingLoadSuccess(:final token) => token!,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Current user')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          CircleAvatar(
            radius: 42,
            backgroundColor: ShopColors.blue,
            backgroundImage: auth.account.photoUrl == null
                ? null
                : NetworkImage(auth.account.photoUrl!),
            child: auth.account.photoUrl == null
                ? Text(
                    auth.account.displayName.substring(0, 1).toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 16),
          Text(
            auth.account.displayName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            shop.currentUser.role.label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: ShopColors.muted),
          ),
          if (auth.message != null) ...[
            const SizedBox(height: 8),
            Text(
              auth.message!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: ShopColors.orange),
            ),
          ],
          const SizedBox(height: 24),
          _InfoTile(label: 'Email', value: auth.account.email),
          _InfoTile(label: 'UID', value: auth.account.id),
          _InfoTile(
            label: 'Providers',
            value: auth.account.providers.join(', '),
          ),
          _InfoTile(
            label: 'Email verified',
            value: auth.account.emailVerified ? 'Yes' : 'No',
          ),
          _InfoTile(
            label: 'Presence',
            value: presence == null
                ? 'Loading…'
                : presence.value == PresenceValue.online
                ? 'Online'
                : 'Offline',
          ),
          _InfoTile(
            label: 'Last activity',
            value: presence?.lastChanged?.toLocal().toString() ?? 'Unknown',
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: ShopColors.card,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'FCM token',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    messagingText,
                    style: const TextStyle(fontSize: 11),
                  ),
                  const SizedBox(height: 8),
                  if (token != null)
                    TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: token));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Token copied.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy_outlined),
                      label: const Text('Copy token'),
                    )
                  else if (messagingState is MessagingLoadFailure ||
                      messagingState is MessagingLoadSuccess)
                    TextButton.icon(
                      onPressed: () => context.read<MessagingBloc>().add(
                        const MessagingStarted(),
                      ),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry registration'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => context.read<AuthBloc>().add(
              PasswordResetSubmitted(auth.account.email),
            ),
            icon: const Icon(Icons.password_outlined),
            label: const Text('Send password reset link'),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () =>
                context.read<AuthBloc>().add(const SignOutSubmitted()),
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: SelectableText(value),
    );
  }
}
