import 'dart:io';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/screens/plans/plans_screen.dart';
import 'package:cribs_agents/screens/properties/components/property_form_sections.dart';
import 'package:cribs_agents/services/plan_service.dart';
import 'package:cribs_agents/services/property_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/content_card.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';

/// Guided 3-step studio flow for listing a new property.
class AddPropertyScreen extends StatefulWidget {
  final PropertyService? propertyService;
  final PlanService? planService;
  final bool skipInitialChecks;

  const AddPropertyScreen({
    super.key,
    this.propertyService,
    this.planService,
    this.skipInitialChecks = false,
  });

  @override
  State<AddPropertyScreen> createState() => _AddPropertyScreenState();
}

class _AddPropertyScreenState extends State<AddPropertyScreen> {
  static const LatLng _initialPosition = LatLng(6.5244, 3.3792);
  static const _stepLabels = ['Basics', 'Space & Price', 'Media'];
  static const _stepTitles = [
    'What are you listing?',
    'Rooms, size & price',
    'Photos & amenities',
  ];
  static const _stepSubtitles = [
    'Choose listing type, property category, and exact address.',
    'Highlight price, total floor area, and room layout.',
    'Add clear photos and select key property amenities.',
  ];

  int _currentStep = 0;
  int _maxVisitedStep = 0;

  String _selectedPropertyType = 'House';
  bool _isForSale = true;
  int _bedrooms = 0;
  int _bathrooms = 0;
  int _kitchens = 0;
  int _toilets = 0;
  int _livingRooms = 0;
  LatLng? _selectedLocation;
  LatLng? _currentLocation;
  GoogleMapController? _mapController;

  int _descriptionWordCount = 0;
  final Set<String> _selectedAmenities = {};

  final _titleController = TextEditingController();
  final _addressController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _propertySizeController = TextEditingController();

  late final PropertyService _propertyService;
  late final PlanService _planService;
  final List<File> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _propertyService = widget.propertyService ?? PropertyService();
    _planService = widget.planService ?? PlanService();
    _descriptionController.addListener(_updateWordCount);
    if (!widget.skipInitialChecks) {
      _getCurrentLocation();
      _checkSubscriptionStatus();
    } else {
      _selectedLocation = _initialPosition;
    }
  }

  Future<void> _checkSubscriptionStatus() async {
    final subscription = await _planService.getCurrentSubscription();
    if (!mounted) return;

    if (subscription == null || subscription['status'] != 'Active') {
      _showSubscriptionRequiredDialog();
      return;
    }

    final endDateStr = subscription['end_date'];
    if (endDateStr != null) {
      try {
        final endDate = DateTime.parse(endDateStr);
        if (DateTime.now().isAfter(endDate)) {
          _showSubscriptionRequiredDialog();
          return;
        }
      } catch (e) {
        debugPrint('Error parsing subscription end date: $e');
      }
    }

    final uploadCount = subscription['upload_count'] ?? 0;
    final propertyLimit = subscription['property_limit'] ?? 5;
    if (uploadCount >= propertyLimit) {
      _showUpgradePlanDialog(uploadCount, propertyLimit);
    }
  }

  void _showSubscriptionRequiredDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CustomAlertDialog(
        title: const Row(
          children: [
            Icon(FeatherIcons.award, color: AppColors.primary, size: 20),
            SizedBox(width: 10),
            Expanded(child: Text('Subscription Required')),
          ],
        ),
        content: const Text(
          'You need an active subscription to upload properties. Please subscribe to a plan to continue.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const PlansScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textInverse,
            ),
            child: const Text('View Plans'),
          ),
        ],
      ),
    );
  }

  void _showUpgradePlanDialog(int currentCount, int limit) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CustomAlertDialog(
        title: const Row(
          children: [
            Icon(FeatherIcons.trendingUp, color: AppColors.warning, size: 20),
            SizedBox(width: 10),
            Expanded(child: Text('Upload Limit Reached')),
          ],
        ),
        content: Text(
          'You have used all $limit property uploads for your current plan. Upgrade to a higher plan to list more properties.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const PlansScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textInverse,
            ),
            child: const Text('Upgrade Plan'),
          ),
        ],
      ),
    );
  }

  void _updateWordCount() {
    final text = _descriptionController.text.trim();
    setState(() {
      _descriptionWordCount =
          text.isEmpty ? 0 : text.split(RegExp(r'\s+')).length;
    });
  }

  void _showErrorSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            _showErrorSnack('Location permission denied');
            setState(() {
              _selectedLocation = _initialPosition;
              _currentLocation = _initialPosition;
            });
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          _showErrorSnack('Location permissions are permanently denied');
          setState(() {
            _selectedLocation = _initialPosition;
            _currentLocation = _initialPosition;
          });
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;
      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
        _selectedLocation = _currentLocation;
      });
      _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: _currentLocation!, zoom: 15.2),
        ),
      );
    } catch (e) {
      debugPrint('Error getting location: $e');
      if (mounted) {
        setState(() {
          _selectedLocation = _initialPosition;
          _currentLocation = _initialPosition;
        });
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _propertySizeController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  void _recenterMap() {
    final target = _currentLocation ?? _initialPosition;
    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: target, zoom: 15.2),
      ),
    );
  }

  Future<void> _pickImages() async {
    if (_selectedImages.length >= 5) {
      _showErrorSnack('You can only upload up to 5 images.');
      return;
    }

    try {
      final pickedFiles = await _picker.pickMultiImage(imageQuality: 80);
      if (pickedFiles.isEmpty) return;

      final remainingSlots = 5 - _selectedImages.length;
      var filesToProcess = pickedFiles;
      if (pickedFiles.length > remainingSlots) {
        filesToProcess = pickedFiles.take(remainingSlots).toList();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Selection restricted to maximum 5 images.'),
              backgroundColor: AppColors.primary,
            ),
          );
        }
      }

      final validImages = <File>[];
      var hasInvalidFiles = false;
      for (final file in filesToProcess) {
        final extension = file.path.split('.').last.toLowerCase();
        if (['jpg', 'jpeg', 'png'].contains(extension)) {
          validImages.add(File(file.path));
        } else {
          hasInvalidFiles = true;
        }
      }

      setState(() => _selectedImages.addAll(validImages));

      if (hasInvalidFiles && mounted) {
        _showErrorSnack(
          'Some files were rejected. Only JPG, JPEG, and PNG are allowed.',
        );
      }
    } catch (e) {
      debugPrint('Error picking images: $e');
      if (mounted) _showErrorSnack('Error picking images: $e');
    }
  }

  bool _validateStep(int step) {
    if (step == 0) {
      if (_titleController.text.trim().isEmpty) {
        _showErrorSnack('Please enter a property title');
        return false;
      }
      if (_addressController.text.trim().isEmpty) {
        _showErrorSnack('Please enter a property address');
        return false;
      }
      return true;
    }

    if (step == 1) {
      if (_priceController.text.trim().isEmpty) {
        _showErrorSnack('Please enter a property price');
        return false;
      }
      final priceInt =
          int.tryParse(_priceController.text.replaceAll(',', '').trim());
      if (priceInt == null || priceInt <= 0) {
        _showErrorSnack('Price must be a valid whole number (no decimals)');
        return false;
      }

      if (_propertySizeController.text.trim().isEmpty) {
        _showErrorSnack('Please enter the property size');
        return false;
      }
      final sizeInt =
          int.tryParse(_propertySizeController.text.replaceAll(',', '').trim());
      if (sizeInt == null || sizeInt <= 0) {
        _showErrorSnack('Property size must be a valid whole number');
        return false;
      }

      if (_descriptionWordCount > 200) {
        _showErrorSnack(
          'Description cannot exceed 200 words (Current: $_descriptionWordCount)',
        );
        return false;
      }
      return true;
    }

    return true;
  }

  void _handleNextOrSubmit() {
    if (_currentStep < _stepLabels.length - 1) {
      if (!_validateStep(_currentStep)) return;
      setState(() {
        _currentStep += 1;
        if (_currentStep > _maxVisitedStep) {
          _maxVisitedStep = _currentStep;
        }
      });
      return;
    }
    _submitPropertyDetails();
  }

  Future<void> _submitPropertyDetails() async {
    if (!_validateStep(0) || !_validateStep(1)) return;

    String toSentenceCase(String text) {
      final trimmed = text.trim();
      if (trimmed.isEmpty) return trimmed;
      if (trimmed.length == 1) return trimmed.toUpperCase();
      return trimmed[0].toUpperCase() + trimmed.substring(1);
    }

    final priceInt =
        int.parse(_priceController.text.replaceAll(',', '').trim());
    final sizeInt =
        int.parse(_propertySizeController.text.replaceAll(',', '').trim());

    setState(() => _isLoading = true);

    try {
      final listingType = _isForSale ? 'For Sale' : 'For Rent';
      final title = toSentenceCase(_titleController.text);
      final address = toSentenceCase(_addressController.text);
      final description = toSentenceCase(_descriptionController.text);
      final location = address.split(',').first.trim();

      final result = await _propertyService.addProperty(
        title: title,
        type: _selectedPropertyType,
        location: location,
        listingType: listingType,
        price: priceInt.toDouble(),
        beds: _bedrooms,
        baths: _bathrooms,
        sqft: sizeInt.toString(),
        description: description,
        address: address,
        latitude: _selectedLocation?.latitude,
        longitude: _selectedLocation?.longitude,
        amenities: _selectedAmenities.toList(),
        propertyImages: _selectedImages,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Property added successfully!'),
            backgroundColor: AppColors.primary,
          ),
        );
        Navigator.of(context).pop(true);
        return;
      }

      if (result['requires_subscription'] == true) {
        _showSubscriptionRequiredDialog();
        return;
      }
      if (result['limit_reached'] == true) {
        _showUpgradePlanDialog(
          result['current_count'] ?? 0,
          result['limit'] ?? 5,
        );
        return;
      }

      final mainMessage =
          result['message']?.toString() ?? 'Failed to add property';
      var detailedErrors = '';
      if (result['errors'] is Map<String, dynamic>) {
        final errors = result['errors'] as Map<String, dynamic>;
        final msgs = <String>[];
        errors.forEach((_, messages) {
          final text = messages is List
              ? messages.first.toString()
              : messages.toString();
          msgs.add('• $text');
        });
        detailedErrors = msgs.join('\n');
      }

      _showErrorSnack(
        detailedErrors.isNotEmpty
            ? 'Please fix the following errors:\n$detailedErrors'
            : mainMessage,
      );
    } catch (e) {
      debugPrint('Error adding property: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _showErrorSnack('Error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeaderBar(
        title: 'List Property',
        subtitle: 'Step ${_currentStep + 1} of ${_stepLabels.length}',
      ),
      body: Column(
        children: [
          PropertyStudioStepHeader(
            currentStep: _currentStep,
            maxReachableStep: _maxVisitedStep,
            stepLabels: _stepLabels,
            title: _stepTitles[_currentStep],
            subtitle: _stepSubtitles[_currentStep],
            onStepTapped: (step) {
              if (step > _currentStep && !_validateStep(_currentStep)) return;
              setState(() => _currentStep = step);
            },
          ),
          const Divider(height: 0.5, thickness: 0.5),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 28),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: KeyedSubtree(
                  key: ValueKey(_currentStep),
                  child: _buildStepBody(),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: PropertyStudioFooterBar(
        currentStep: _currentStep,
        totalSteps: _stepLabels.length,
        submitLabel: 'Publish Property',
        isLoading: _isLoading,
        onBack: () {
          if (_currentStep > 0) {
            setState(() => _currentStep -= 1);
          }
        },
        onNextOrSubmit: _handleNextOrSubmit,
      ),
    );
  }

  Widget _buildStepBody() {
    switch (_currentStep) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PropertyListingTypeCard(
              isForSale: _isForSale,
              onChanged: (isForSale) => setState(() => _isForSale = isForSale),
            ),
            const SizedBox(height: 14),
            ContentCard(
              title: 'Location & Identity',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PropertyTypeSelector(
                    selectedType: _selectedPropertyType,
                    onSelected: (type) =>
                        setState(() => _selectedPropertyType = type),
                  ),
                  const SizedBox(height: 18),
                  LabeledTextField(
                    label: 'Property Title',
                    hintText: 'e.g. Modern 3-Bedroom Apartment',
                    controller: _titleController,
                  ),
                  const SizedBox(height: 16),
                  LabeledTextField(
                    label: 'Address',
                    hintText: 'Street, neighborhood, and city',
                    controller: _addressController,
                  ),
                  const SizedBox(height: 18),
                  PropertyMapLocationPicker(
                    initialPosition: _initialPosition,
                    selectedLocation: _selectedLocation,
                    onMapCreated: (controller) => _mapController = controller,
                    onLocationChanged: (loc) =>
                        setState(() => _selectedLocation = loc),
                    onFullMapPicked: (loc) {
                      setState(() => _selectedLocation = loc);
                      _mapController?.animateCamera(
                        CameraUpdate.newLatLng(loc),
                      );
                    },
                    onRecenter: _recenterMap,
                    onZoomIn: () =>
                        _mapController?.animateCamera(CameraUpdate.zoomIn()),
                    onZoomOut: () =>
                        _mapController?.animateCamera(CameraUpdate.zoomOut()),
                  ),
                ],
              ),
            ),
          ],
        );

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PropertyPriceHeadlineField(
              controller: _priceController,
              listingType: _isForSale ? 'For Sale' : 'For Rent',
            ),
            const SizedBox(height: 14),
            ContentCard(
              title: 'Size & Rooms',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LabeledTextField(
                    label: 'Property Size (sq ft)',
                    hintText: 'Enter total floor area',
                    controller: _propertySizeController,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 18),
                  PropertyRoomStepperGrid(
                    items: [
                      RoomCounterItem(
                        label: 'Bedrooms',
                        value: _bedrooms,
                        icon: Icons.bed_outlined,
                        onChanged: (v) => setState(() => _bedrooms = v),
                      ),
                      RoomCounterItem(
                        label: 'Bathrooms',
                        value: _bathrooms,
                        icon: Icons.bathtub_outlined,
                        onChanged: (v) => setState(() => _bathrooms = v),
                      ),
                      RoomCounterItem(
                        label: 'Kitchens',
                        value: _kitchens,
                        icon: Icons.kitchen_outlined,
                        onChanged: (v) => setState(() => _kitchens = v),
                      ),
                      RoomCounterItem(
                        label: 'Toilets',
                        value: _toilets,
                        icon: Icons.wc_outlined,
                        onChanged: (v) => setState(() => _toilets = v),
                      ),
                      RoomCounterItem(
                        label: 'Living Rooms',
                        value: _livingRooms,
                        icon: Icons.chair_outlined,
                        onChanged: (v) => setState(() => _livingRooms = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  LabeledTextField(
                    label: 'Description',
                    hintText: 'Highlight key features, neighborhood, and terms',
                    controller: _descriptionController,
                    maxLines: 4,
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '$_descriptionWordCount / 200 words',
                      style: AppTextStyles.caption.copyWith(
                        color: _descriptionWordCount > 200
                            ? AppColors.danger
                            : AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PropertyImageUploadCard(
              newImages: _selectedImages,
              onAddImages: _pickImages,
              onRemoveNew: (idx) =>
                  setState(() => _selectedImages.removeAt(idx)),
            ),
            const SizedBox(height: 14),
            PropertyAmenitiesCard(
              selectedAmenities: _selectedAmenities,
              onToggleAmenity: (amenity) {
                setState(() {
                  if (_selectedAmenities.contains(amenity)) {
                    _selectedAmenities.remove(amenity);
                  } else {
                    _selectedAmenities.add(amenity);
                  }
                });
              },
            ),
          ],
        );
    }
  }
}
