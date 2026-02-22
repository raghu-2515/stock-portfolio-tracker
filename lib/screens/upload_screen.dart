import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/portfolio_provider.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  bool _isDragOver = false;

  @override
  Widget build(BuildContext context) {
    return Consumer<PortfolioProvider>(
      builder: (context, provider, child) {
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInstructions(),
              const SizedBox(height: 32),
              _buildUploadArea(provider),
              const SizedBox(height: 32),
              if (provider.isLoading) _buildLoadingIndicator(),
              if (provider.errorMessage.isNotEmpty)
                _buildErrorMessage(provider.errorMessage),
              if (provider.portfolios.isNotEmpty)
                _buildSuccessMessage(provider),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInstructions() {
    return Card(
      elevation: 0,
      color: const Color(0xFFF0F9FF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  color: Color(0xFF0891B2),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  'Upload Instructions',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0891B2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Please upload an Excel file (.xlsx) containing your portfolio data with the following columns:',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF374151),
              ),
            ),
            const SizedBox(height: 12),
            _buildInstructionItem('Portfolio Name: Name of the portfolio'),
            _buildInstructionItem(
              'Stock Symbol: Stock ticker symbol (e.g., AAPL, GOOGL)',
            ),
            _buildInstructionItem('Stock Name: Full name of the company'),
            _buildInstructionItem('Quantity: Number of shares owned'),
            _buildInstructionItem(
              'Average Cost: Average purchase price per share',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '• ',
            style: TextStyle(color: Color(0xFF0891B2), fontSize: 16),
          ),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF374151),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadArea(PortfolioProvider provider) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isDragOver = true),
      onExit: (_) => setState(() => _isDragOver = false),
      child: GestureDetector(
        onTap: () => _selectFile(provider),
        child: Container(
          width: double.infinity,
          height: 300,
          decoration: BoxDecoration(
            color: _isDragOver ? const Color(0xFFF0F4FF) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _isDragOver
                  ? const Color(0xFF667EEA)
                  : const Color(0xFFE5E7EB),
              width: 2,
              style: BorderStyle.solid,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08000000),
                blurRadius: 10,
                spreadRadius: 0,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4FF),
                  borderRadius: BorderRadius.circular(40),
                ),
                child: const Icon(
                  Icons.cloud_upload_outlined,
                  size: 40,
                  color: Color(0xFF667EEA),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Drag and drop your Excel file here',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'or click to browse files',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _selectFile(provider),
                icon: const Icon(Icons.upload_file, size: 20),
                label: const Text('Select Excel File'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF667EEA),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Supported formats: .xlsx',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: const Color(0xFF9CA3AF),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const CircularProgressIndicator(color: Color(0xFF667EEA)),
            const SizedBox(height: 16),
            Text(
              'Processing your portfolio...',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This may take a few moments while we fetch current stock prices.',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF6B7280),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorMessage(String error) {
    return Card(
      elevation: 0,
      color: const Color(0xFFFEF2F2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Color(0xFFEF4444), size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upload Failed',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFEF4444),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    error,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: const Color(0xFF7F1D1D),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessMessage(PortfolioProvider provider) {
    return Card(
      elevation: 0,
      color: const Color(0xFFF0FDF4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: Color(0xFF22C55E),
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upload Successful!',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF22C55E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Successfully processed ${provider.portfolios.length} portfolio(s). You can now view them in the Dashboard.',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: const Color(0xFF166534),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectFile(PortfolioProvider provider) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        PlatformFile file = result.files.first;
        if (file.bytes != null) {
          await provider.uploadPortfolioFile(file.bytes!, file.name);
        } else {
          provider.setError('Failed to read file data');
        }
      }
    } catch (e) {
      provider.setError('Error selecting file: $e');
    }
  }
}
