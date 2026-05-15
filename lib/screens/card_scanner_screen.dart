import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../models/card_details.dart';
import '../parsers/card_parser.dart';
import '../widgets/extracted_data_card.dart';

class CardScannerScreen extends StatefulWidget {
  const CardScannerScreen({super.key});

  @override
  State<CardScannerScreen> createState() => _CardScannerScreenState();
}

class _CardScannerScreenState extends State<CardScannerScreen> {
  final ImagePicker _picker = ImagePicker();

  XFile? _image;
  CardDetails? _result;
  bool _isProcessing = false;
  String? _errorMessage;

  Future<void> _pickAndProcess(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 90,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (picked == null) return;

      setState(() {
        _image = picked;
        _result = null;
        _errorMessage = null;
        _isProcessing = true;
      });

      final rawText = await _runOcr(picked.path);

      if (rawText.trim().isEmpty) {
        setState(() {
          _isProcessing = false;
          _errorMessage =
              'No text detected. Try a well-lit, focused image.';
        });
        return;
      }

      final details = parseCard(rawText);

      setState(() {
        _isProcessing = false;
        _result = details;
        if (!details.hasData) {
          _errorMessage =
              'Could not extract card details. Ensure the card is fully visible and in focus.';
        }
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _errorMessage = 'An error occurred during scanning. Please try again.';
      });
    }
  }

  Future<String> _runOcr(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      return recognized.text;
    } finally {
      recognizer.close();
    }
  }

  void _reset() {
    setState(() {
      _image = null;
      _result = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        title: const Text('Card Scanner',
            style: TextStyle(fontWeight: FontWeight.w600)),
        centerTitle: true,
        actions: [
          if (_image != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Reset',
              onPressed: _reset,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Image preview
              _image == null
                  ? const ScanPlaceholder(
                      label: 'Scan a credit or debit card')
                  : Container(
                      constraints: const BoxConstraints(maxHeight: 280),
                      decoration: BoxDecoration(
                        color: Colors.black12,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(_image!.path),
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
              const SizedBox(height: 20),

              // Source buttons
              if (!_isProcessing) ...[
                Row(
                  children: [
                    Expanded(
                      child: _SourceButton(
                        icon: Icons.camera_alt_rounded,
                        label: 'Camera',
                        onTap: () => _pickAndProcess(ImageSource.camera),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SourceButton(
                        icon: Icons.photo_library_rounded,
                        label: 'Gallery',
                        onTap: () => _pickAndProcess(ImageSource.gallery),
                      ),
                    ),
                  ],
                ),
              ],

              // Loading indicator
              if (_isProcessing) ...[
                const SizedBox(height: 8),
                const Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Extracting card details…',
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              ],

              // Error state
              if (_errorMessage != null) ...[
                const SizedBox(height: 20),
                ErrorBanner(message: _errorMessage!),
              ],

              // Results
              if (_result != null && _result!.hasData) ...[
                const SizedBox(height: 24),
                ExtractedDataCard(
                  title: 'Card Details',
                  badge: ValidityBadge(isValid: _result!.isValid),
                  fields: [
                    DataField(
                      label: 'Card Number',
                      value: _result!.maskedCardNumber.isNotEmpty
                          ? _result!.maskedCardNumber
                          : null,
                    ),
                    DataField(
                      label: 'Expiry Date',
                      value: _result!.expiryDate,
                    ),
                    DataField(
                      label: 'Card Holder',
                      value: _result!.cardHolderName,
                    ),
                  ],
                ),

                // Show raw number (unmasked) in a subtle hint below for demo
                if (_result!.cardNumber != null) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Raw number hidden for security — tap to reveal',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey[400]),
                    ),
                  ),
                ],
              ],

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SourceButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
