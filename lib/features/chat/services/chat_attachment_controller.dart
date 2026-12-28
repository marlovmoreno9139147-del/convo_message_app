import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/cloudinary_config.dart';
import '../../../core/utils/url_utils.dart';
import '../models/chat_message.dart';
import '../models/message_attachment.dart';
import '../widgets/attachments/organisms/attachment_picker_sheet.dart';
import 'attachment_picker_service.dart';
import 'chat_service.dart';
import 'file_download_service.dart';
import 'link_preview_service.dart';
import 'voice_playback_controller.dart';
import 'voice_recorder_service.dart';

enum _PendingKind { image, voice, file }

class _PendingUpload {
  const _PendingUpload({
    required this.chatId,
    required this.kind,
    this.picked,
    this.voiceNote,
    this.caption = '',
  });

  final String chatId;
  final _PendingKind kind;
  final PickedAttachment? picked;
  final RecordedVoiceNote? voiceNote;
  final String caption;
}

class ChatAttachmentController extends ChangeNotifier {
  ChatAttachmentController({
    required this.chatService,
    required this.composerController,
    required this.isGroup,
    required this.getChatId,
    required this.getCurrentUid,
    required this.onError,
    required this.onPermissionPermanentlyDenied,
    required this.onScrollToBottom,
    this.getPeerUid,
    AttachmentPickerService? pickerService,
    VoiceRecorderService? voiceRecorder,
    VoicePlaybackController? playbackController,
    LinkPreviewService? linkPreviewService,
    FileDownloadService? fileDownloadService,
  }) : pickerService = pickerService ?? AttachmentPickerService(),
       voiceRecorder = voiceRecorder ?? VoiceRecorderService(),
       playbackController = playbackController ?? VoicePlaybackController(),
       linkPreviewService = linkPreviewService ?? LinkPreviewService(),
       fileDownloadService = fileDownloadService ?? FileDownloadService() {
    this.voiceRecorder.addListener(_handleRecorderChanged);
    composerController.addListener(_handleDraftChanged);
  }

  final ChatService chatService;
  final TextEditingController composerController;
  final bool isGroup;
  final String? Function() getChatId;
  final String? Function()? getPeerUid;
  final String? Function() getCurrentUid;
  final ValueChanged<String> onError;
  final ValueChanged<String> onPermissionPermanentlyDenied;
  final VoidCallback onScrollToBottom;

  final AttachmentPickerService pickerService;
  final VoiceRecorderService voiceRecorder;
  final VoicePlaybackController playbackController;
  final LinkPreviewService linkPreviewService;
  final FileDownloadService fileDownloadService;

  /// Fires only when optimistic messages or file download states change, so
  /// 120 ms recording ticks never rebuild the message list.
  final ValueNotifier<int> messageListRevision = ValueNotifier<int>(0);

  final List<ChatMessage> _pendingMessages = <ChatMessage>[];
  final Map<String, _PendingUpload> _pendingUploads =
      <String, _PendingUpload>{};
  final Set<String> _downloadingFileIds = <String>{};

  PickedAttachment? _stagedAttachment;
  MessageLinkPreview? _linkPreview;
  bool _isLoadingLinkPreview = false;
  bool _isStoppingVoice = false;
  bool _disposed = false;

  Timer? _linkDebounce;
  String? _pendingLinkUrl;
  String? _dismissedLinkUrl;
  String _lastObservedText = '';

  PickedAttachment? get stagedAttachment => _stagedAttachment;
  MessageLinkPreview? get linkPreview => _linkPreview;
  bool get isLoadingLinkPreview => _isLoadingLinkPreview;
  bool get isRecording => voiceRecorder.isRecording;
  Duration get recordingDuration => voiceRecorder.elapsed;
  List<double> get recordingAmplitudes => voiceRecorder.liveAmplitudes;

  bool isDownloadingFile(String messageId) =>
      _downloadingFileIds.contains(messageId);

  /// Prepends local sending/failed bubbles ahead of Firestore messages.
  List<ChatMessage> mergeMessages(List<ChatMessage> serverMessages) {
    if (_pendingMessages.isEmpty) return serverMessages;
    return <ChatMessage>[..._pendingMessages, ...serverMessages];
  }

  void _handleRecorderChanged() {
    if (_disposed) return;
    notifyListeners();
  }

  void _handleDraftChanged() {
    if (_disposed) return;
    final text = composerController.text;
    if (text == _lastObservedText) return;
    _lastObservedText = text;

    if (_stagedAttachment != null) return;

    final firstUrl = UrlUtils.extractFirstUrl(text.trim());
    if (firstUrl == null) {
      _clearLinkPreviewState(clearDismissed: true);
      return;
    }

    if (firstUrl == _dismissedLinkUrl || firstUrl == _linkPreview?.url) return;
    if (firstUrl == _pendingLinkUrl && _isLoadingLinkPreview) return;

    _linkDebounce?.cancel();
    _pendingLinkUrl = firstUrl;
    _linkPreview = null;
    _isLoadingLinkPreview = true;
    notifyListeners();

    _linkDebounce = Timer(const Duration(milliseconds: 450), () async {
      final preview = await linkPreviewService.fetchPreview(firstUrl);
      if (_disposed ||
          _stagedAttachment != null ||
          _pendingLinkUrl != firstUrl ||
          _dismissedLinkUrl == firstUrl) {
        return;
      }

      _isLoadingLinkPreview = false;
      _linkPreview = (preview != null && preview.hasMetadata) ? preview : null;
      notifyListeners();
    });
  }

  void dismissPreview() {
    if (_stagedAttachment != null) {
      _stagedAttachment = null;
      notifyListeners();
      _handleDraftChanged();
      return;
    }

    if (_pendingLinkUrl != null) {
      _dismissedLinkUrl = _pendingLinkUrl;
    } else if (_linkPreview != null) {
      _dismissedLinkUrl = _linkPreview!.url;
    }
    _clearLinkPreviewState(clearDismissed: false);
  }

  void _clearLinkPreviewState({required bool clearDismissed}) {
    _linkDebounce?.cancel();
    _linkDebounce = null;
    _pendingLinkUrl = null;
    if (clearDismissed) _dismissedLinkUrl = null;
    if (_linkPreview != null || _isLoadingLinkPreview) {
      _linkPreview = null;
      _isLoadingLinkPreview = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> pickFromAction(AttachmentPickerAction action) async {
    try {
      final picked = switch (action) {
        AttachmentPickerAction.gallery => await pickerService.pickImage(
          ImageSource.gallery,
        ),
        AttachmentPickerAction.camera => await pickerService.pickImage(
          ImageSource.camera,
        ),
        AttachmentPickerAction.file => await pickerService.pickFile(),
      };
      if (picked == null || _disposed) return;

      _clearLinkPreviewState(clearDismissed: true);
      _stagedAttachment = picked;
      notifyListeners();
    } on ChatFailure catch (e) {
      if (!_disposed) onError(e.message);
    } catch (_) {
      if (!_disposed) onError('Could not select that attachment.');
    }
  }

  /// Sends a staged image/file (with optional caption) or a text/link message.
  Future<void> send() async {
    final chatId = getChatId();
    if (chatId == null) return;

    final staged = _stagedAttachment;
    if (staged != null) {
      final caption = composerController.text.trim();
      _stagedAttachment = null;
      _lastObservedText = '';
      composerController.clear();
      _clearLinkPreviewState(clearDismissed: true);
      notifyListeners();
      onScrollToBottom();

      if (staged.kind == PickedAttachmentKind.image) {
        unawaited(_enqueueImageUpload(chatId, staged, caption));
      } else {
        unawaited(_enqueueFileUpload(chatId, staged, caption));
      }
      return;
    }

    final text = composerController.text.trim();
    if (text.isEmpty) return;

    final preview = _linkPreview;
    _lastObservedText = '';
    composerController.clear();
    _clearLinkPreviewState(clearDismissed: true);
    onScrollToBottom();

    try {
      if (isGroup) {
        await chatService.sendGroupTextMessage(
          chatId: chatId,
          text: text,
          linkPreview: preview,
        );
      } else {
        final peerUid = getPeerUid?.call();
        if (peerUid == null || peerUid.isEmpty) {
          throw const ChatFailure('Invalid recipient.');
        }
        await chatService.sendTextMessage(
          chatId: chatId,
          peerUid: peerUid,
          text: text,
          linkPreview: preview,
        );
      }
    } on ChatFailure catch (e) {
      _restoreDraftIfEmpty(text);
      if (!_disposed) onError(e.message);
    } catch (_) {
      _restoreDraftIfEmpty(text);
      if (!_disposed) onError('Failed to send message.');
    }
  }

  void _restoreDraftIfEmpty(String text) {
    if (_disposed || composerController.text.trim().isNotEmpty) return;
    composerController.text = text;
    composerController.selection = TextSelection.fromPosition(
      TextPosition(offset: text.length),
    );
  }

  Future<void> startVoiceRecording() async {
    if (getChatId() == null || voiceRecorder.isRecording) return;

    try {
      await playbackController.stop();
      await voiceRecorder.start(
        onMaxDurationReached: () {
          unawaited(stopAndSendVoiceRecording());
        },
      );
    } on VoicePermissionException catch (e) {
      if (_disposed) return;
      if (e.permanentlyDenied) {
        onPermissionPermanentlyDenied(e.message);
      } else {
        onError(e.message);
      }
    } catch (_) {
      if (!_disposed) onError('Could not start voice recording.');
    }
  }

  Future<void> cancelVoiceRecording() async {
    await voiceRecorder.cancel();
  }

  Future<void> stopAndSendVoiceRecording() async {
    final chatId = getChatId();
    if (_isStoppingVoice || !voiceRecorder.isRecording) return;
    _isStoppingVoice = true;

    try {
      final note = await voiceRecorder.stop();
      if (note == null) {
        if (!_disposed) onError('Voice message was too short.');
        return;
      }
      // Bytes are already in memory, so clean up the temp file immediately.
      await voiceRecorder.deleteTempFile(note.tempPath);
      if (chatId == null || _disposed) return;

      onScrollToBottom();
      unawaited(_enqueueVoiceUpload(chatId, note));
    } on ChatFailure catch (e) {
      if (!_disposed) onError(e.message);
    } catch (_) {
      if (!_disposed) onError('Could not save voice recording.');
    } finally {
      _isStoppingVoice = false;
    }
  }

  Future<void> _enqueueImageUpload(
    String chatId,
    PickedAttachment picked,
    String caption,
  ) async {
    final localId = 'local_img_${DateTime.now().microsecondsSinceEpoch}';
    final message = ChatMessage(
      id: localId,
      senderId: getCurrentUid() ?? '',
      text: caption,
      type: ChatMessageType.image.value,
      createdAt: DateTime.now(),
      uploadStatus: MessageUploadStatus.sending,
      localBytes: picked.bytes,
      attachment: MessageAttachment(
        url: '',
        fileName: picked.fileName,
        mimeType: picked.mimeType,
        sizeBytes: picked.sizeBytes,
        width: picked.width,
        height: picked.height,
      ),
    );
    final payload = _PendingUpload(
      chatId: chatId,
      kind: _PendingKind.image,
      picked: picked,
      caption: caption,
    );

    _pendingMessages.insert(0, message);
    _pendingUploads[localId] = payload;
    _bumpMessageList();

    await _executeUpload(localId, payload);
  }

  Future<void> _enqueueFileUpload(
    String chatId,
    PickedAttachment picked,
    String caption,
  ) async {
    final localId = 'local_file_${DateTime.now().microsecondsSinceEpoch}';
    final message = ChatMessage(
      id: localId,
      senderId: getCurrentUid() ?? '',
      text: caption,
      type: ChatMessageType.file.value,
      createdAt: DateTime.now(),
      uploadStatus: MessageUploadStatus.sending,
      attachment: MessageAttachment(
        url: '',
        fileName: picked.fileName,
        mimeType: picked.mimeType,
        sizeBytes: picked.sizeBytes,
      ),
    );
    final payload = _PendingUpload(
      chatId: chatId,
      kind: _PendingKind.file,
      picked: picked,
      caption: caption,
    );

    _pendingMessages.insert(0, message);
    _pendingUploads[localId] = payload;
    _bumpMessageList();

    await _executeUpload(localId, payload);
  }

  Future<void> _enqueueVoiceUpload(
    String chatId,
    RecordedVoiceNote note,
  ) async {
    final localId = 'local_voice_${DateTime.now().microsecondsSinceEpoch}';
    final message = ChatMessage(
      id: localId,
      senderId: getCurrentUid() ?? '',
      text: '',
      type: ChatMessageType.voice.value,
      createdAt: DateTime.now(),
      uploadStatus: MessageUploadStatus.sending,
      attachment: MessageAttachment(
        url: '',
        mimeType: note.mimeType,
        sizeBytes: note.bytes.length,
        durationMs: note.durationMs,
        waveform: note.waveform,
      ),
    );
    final payload = _PendingUpload(
      chatId: chatId,
      kind: _PendingKind.voice,
      voiceNote: note,
    );

    _pendingMessages.insert(0, message);
    _pendingUploads[localId] = payload;
    _bumpMessageList();

    await _executeUpload(localId, payload);
  }

  Future<void> retryPendingMessage(String localId) async {
    final payload = _pendingUploads[localId];
    final idx = _pendingMessages.indexWhere((m) => m.id == localId);
    if (payload == null || idx == -1) return;
    if (_pendingMessages[idx].uploadStatus == MessageUploadStatus.sending) {
      return;
    }

    _setPendingStatus(localId, MessageUploadStatus.sending);
    await _executeUpload(localId, payload);
  }

  Future<void> _executeUpload(String localId, _PendingUpload payload) async {
    try {
      final peerUid = isGroup ? null : getPeerUid?.call();
      switch (payload.kind) {
        case _PendingKind.image:
          final picked = payload.picked!;
          await chatService.sendImageMessage(
            chatId: payload.chatId,
            isGroup: isGroup,
            peerUid: peerUid,
            bytes: picked.bytes,
            caption: payload.caption,
            extension: picked.extension,
            mimeType: picked.mimeType,
            width: picked.width,
            height: picked.height,
            uploadPreset: CloudinaryConfig.chatAttachmentUploadPreset,
          );
        case _PendingKind.voice:
          final note = payload.voiceNote!;
          await chatService.sendVoiceMessage(
            chatId: payload.chatId,
            isGroup: isGroup,
            peerUid: peerUid,
            bytes: note.bytes,
            durationMs: note.durationMs,
            extension: note.extension,
            mimeType: note.mimeType,
            waveform: note.waveform,
            uploadPreset: CloudinaryConfig.chatAttachmentUploadPreset,
          );
        case _PendingKind.file:
          final picked = payload.picked!;
          await chatService.sendFileMessage(
            chatId: payload.chatId,
            isGroup: isGroup,
            peerUid: peerUid,
            bytes: picked.bytes,
            fileName: picked.fileName,
            caption: payload.caption,
            mimeType: picked.mimeType,
            uploadPreset: CloudinaryConfig.chatAttachmentUploadPreset,
          );
      }

      _pendingMessages.removeWhere((m) => m.id == localId);
      _pendingUploads.remove(localId);
      _bumpMessageList();
    } on ChatFailure catch (e) {
      _setPendingStatus(localId, MessageUploadStatus.failed);
      if (!_disposed) onError(e.message);
    } catch (_) {
      _setPendingStatus(localId, MessageUploadStatus.failed);
      if (!_disposed) onError('Upload failed. Tap the message to retry.');
    }
  }

  void _setPendingStatus(String localId, MessageUploadStatus status) {
    final idx = _pendingMessages.indexWhere((m) => m.id == localId);
    if (idx == -1) return;
    final current = _pendingMessages[idx];
    _pendingMessages[idx] = ChatMessage(
      id: current.id,
      senderId: current.senderId,
      text: current.text,
      type: current.type,
      createdAt: current.createdAt,
      reactions: current.reactions,
      attachment: current.attachment,
      linkPreview: current.linkPreview,
      uploadStatus: status,
      localFilePath: current.localFilePath,
      localBytes: current.localBytes,
    );
    _bumpMessageList();
  }

  Future<void> openFile({
    required String messageId,
    required MessageAttachment attachment,
  }) async {
    if (_downloadingFileIds.contains(messageId) ||
        attachment.url.trim().isEmpty) {
      return;
    }

    _downloadingFileIds.add(messageId);
    _bumpMessageList();
    try {
      await fileDownloadService.openAttachment(attachment);
    } on ChatFailure catch (e) {
      if (!_disposed) onError(e.message);
    } catch (_) {
      if (!_disposed) onError('Could not open this file.');
    } finally {
      _downloadingFileIds.remove(messageId);
      _bumpMessageList();
    }
  }

  Future<void> openLink(String rawUrl) async {
    final uri = UrlUtils.normalizeHttpUri(rawUrl);
    if (uri == null) {
      if (!_disposed) onError('Invalid link.');
      return;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && !_disposed) {
        onError('Could not open this link.');
      }
    } catch (_) {
      if (!_disposed) onError('Could not open this link.');
    }
  }

  Future<void> stopMedia() async {
    if (voiceRecorder.isRecording) {
      await voiceRecorder.cancel();
    }
    await playbackController.stop();
  }

  void handleAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(stopMedia());
    }
  }

  void _bumpMessageList() {
    if (_disposed) return;
    messageListRevision.value++;
  }

  @override
  void dispose() {
    _disposed = true;
    _linkDebounce?.cancel();
    composerController.removeListener(_handleDraftChanged);
    voiceRecorder.removeListener(_handleRecorderChanged);
    voiceRecorder.dispose();
    playbackController.dispose();
    linkPreviewService.dispose();
    fileDownloadService.dispose();
    messageListRevision.dispose();
    super.dispose();
  }
}
