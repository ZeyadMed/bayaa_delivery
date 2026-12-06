import 'dart:io';

import 'package:bayaa_delivery/extensions/context_extension.dart';
import 'package:flutter/material.dart';

import '../bloc/widgets/label.dart';
import '../helpers/image_picker_helper.dart';

class FilePickerWidget extends StatefulWidget {
  final String headerText;
  final String footerText;
  final double? horisontalPadding;
  final ValueChanged<File?> onFilePicked;
  final File? selectedFile;
  final String? Function(File?)? validator; // Added validator parameter

  const FilePickerWidget({
    super.key,
    required this.headerText,
    required this.footerText,
    required this.onFilePicked,
    this.selectedFile,
    this.horisontalPadding,
    this.validator, // Added to constructor
  });

  @override
  State<FilePickerWidget> createState() => _FilePickerWidgetState();
}

class _FilePickerWidgetState extends State<FilePickerWidget> {
  File? _localFile;

  @override
  void didUpdateWidget(covariant FilePickerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedFile != oldWidget.selectedFile) {
      _localFile = widget.selectedFile;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormField<File>(
      initialValue: widget.selectedFile,
      validator: widget.validator, // Use the provided validator
      builder: (FormFieldState<File> field) {
        // Update the field state when a new file is picked
        void onFilePicked(File? file) {
          setState(() {
            _localFile = file;
            field.didChange(file); // Update FormField state
          });
          widget.onFilePicked(file);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () {
                ImagePickerHelper.showImagePicker(context, (image) {
                  onFilePicked(image);
                });
              },
              child: Container(
                margin: EdgeInsets.symmetric(
                  horizontal: widget.horisontalPadding ?? 8,
                ),
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: field.hasError
                        ? Theme.of(context).colorScheme.error
                        : Colors.grey.shade300,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LocalizedLabel(
                      text: widget.headerText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: const Color.fromRGBO(156, 163, 175, 1),
                      ),
                    ),
                    const SizedBox(height: 8),
                    (_localFile != null)
                        ? Center(
                            child: Image.file(
                              _localFile!,
                              height: 120,
                              fit: BoxFit.contain,
                            ),
                          )
                        : Column(
                            children: [
                              const Center(
                                child: Icon(Icons.photo_library_outlined),
                              ),
                              const SizedBox(height: 8),
                              LocalizedLabel(
                                text: widget.footerText,
                                maxLines: 2,
                                style: context.textTheme.bodyMedium?.copyWith(
                                  color: Colors.grey,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                  ],
                ),
              ),
            ),
            if (field.hasError) ...[
              const SizedBox(height: 8),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.horisontalPadding ?? 8,
                ),
                child: Text(
                  field.errorText!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: context.textTheme.bodySmall?.fontSize,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
