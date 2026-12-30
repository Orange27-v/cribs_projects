import 'dart:io';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/models/property.dart';
import 'package:cribs_agents/screens/properties/components/property_form_sections.dart';
import 'package:cribs_agents/services/property_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/content_card.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';

/// Guided 3-step studio flow for editing an existing property with free jumping
/// across all sections.
class EditPropertyScreen extends StatefulWidget {
  final Property property;
  final PropertyService? propertyService;
  final bool skipInitialLocationFetch;

  const EditPropertyScreen({
    super.key,
    required this.property,
    this.propertyService,
    this.skipInitialLocationFetch = false,
  });

  @override
  State<EditPropertyScreen> createState() => _EditPropertyScreenState();
}

class _EditPropertyScreenState extends State<EditPropertyScreen> {
  static const LatLng _initialPosition = LatLng(6.5244, 3.3792);
  static const _stepLabels = ['Basics', 'Space & Price', 'Media'];
  static const _stepTitles = [
    'Basics & location',
    'Rooms, size & price',
    'Photos & amenities',
  ];
  static const _stepSubtitles = [
    'Adjust listing category, title, or pin address.',
    'Update asking price, dimensions, or description.',
    'Manage gallery photos and property amenities.',
  ];

  int _currentStep = 0;

  late String _selectedPropertyType;
  late bool _isForSale;
  late int _bedrooms;
  late int _bathrooms;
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
  bool _isLoading = false;

  final List<File> _newImages = [];
  List<String> _existingImages = [];
  final List<String> _imagesToDelete = [];
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _propertyService = widget.propertyService ?? PropertyService();
    final p = widget.property;

    _selectedPropertyType = p.type.isNotEmpty ? p.type : 'House';
    _isForSale = p.listingType == 'For Sale';
    _bedrooms = p.beds;
    _bathrooms = p.baths;

    _titleController.text = p.title;
    _addressController.text = p.address ?? p.location;
    _descriptionController.text = p.description ?? '';
    _priceController.text =
        p.price % 1 == 0 ? p.price.toInt().toString() : p.price.toString();
    _propertySizeController.text = p.sqft ?? '';

    if (p.images != null) {
      _existingImages = List<String>.from(p.images!);
    }

    if (p.latitude != null && p.longitude != null) {
      _selectedLocation = LatLng(p.latitude!, p.longitude!);
    }

    if (p.amenities != null) {
      _selectedAmenities.addAll(p.amenities!);
    }

    _descriptionController.addListener(_updateWordCount);
    _updateWordCount();
    if (!widget.skipInitialLocationFetch) {
      _getCurrentLocation();
    } else {
      _selectedLocation ??= _initialPosition;
    }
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

  Future<void> _pickImages() async {
    final currentCount = _existingImages.length + _newImages.length;
    if (currentCount >= 5) {
      _showErrorSnack('You can only upload up to 5 images.');
      return;
    }

    try {
      final pickedFiles = await _picker.pickMultiImage(imageQuality: 80);
      if (pickedFiles.isEmpty) return;

      final remainingSlots = 5 - currentCount;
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

      setState(() => _newImages.addAll(validImages));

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

  void _removeExistingImage(int index) {
    setState(() {
      _imagesToDelete.add(_existingImages[index]);
      _existingImages.removeAt(index);
    });
  }

  void _removeNewImage(int index) {
    setState(() => _newImages.removeAt(index));
  }

  Future<void> _getCurrentLocation() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            setState(() {
              _currentLocation = _initialPosition;
              _selectedLocation ??= _initialPosition;
            });
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _currentLocation = _initialPosition;
            _selectedLocation ??= _initialPosition;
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
        _selectedLocation ??= _currentLocation;
      });

      if (widget.property.latitude == null ||
          widget.property.longitude == null) {
        _mapController?.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: _currentLocation!, zoom: 15.2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
      if (mounted) {
        setState(() {
          _currentLocation = _initialPosition;
          _selectedLocation ??= _initialPosition;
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

  Future<void> _recenterMap() async {
    if (_currentLocation == null) {
      await _getCurrentLocation();
    }
    final target = _currentLocation ?? _selectedLocation ?? _initialPosition;
    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: target, zoom: 15.2),
      ),
    );
  }

  bool _validateAllFields() {
    if (_titleController.text.trim().isEmpty) {
      setState(() => _currentStep = 0);
      _showErrorSnack('Please enter a property title');
      return false;
    }
    if (_addressController.text.trim().isEmpty) {
      setState(() => _currentStep = 0);
      _showErrorSnack('Please enter a property address');
      return false;
    }
    final parsedPrice = double.tryParse(
      _priceController.text.replaceAll(',', '').trim(),
    );
    if (parsedPrice == null || parsedPrice <= 0) {
      setState(() => _currentStep = 1);
      _showErrorSnack('Please enter a valid property price');
      return false;
    }
    if (_descriptionWordCount > 200) {
      setState(() => _currentStep = 1);
      _showErrorSnack(
        'Description cannot exceed 200 words (Current: $_descriptionWordCount)',
      );
      return false;
    }
    return true;
  }

  Future<void> _updatePropertyDetails() async {
    if (!_validateAllFields()) return;

    final parsedPrice = double.parse(
      _priceController.text.replaceAll(',', '').trim(),
    );

    setState(() => _isLoading = true);

    try {
      final listingType = _isForSale ? 'For Sale' : 'For Rent';
      final result = await _propertyService.updateProperty(
        propertyId: widget.property.propertyId,
        title: _titleController.text.trim(),
        type: _selectedPropertyType,
        location: _addressController.text.split(',').first.trim(),
        listingType: listingType,
        price: parsedPrice,
        beds: _bedrooms,
        baths: _bathrooms,
        sqft: _propertySizeController.text.trim().isNotEmpty
            ? _propertySizeController.text.trim()
            : null,
        description: _descriptionController.text.trim().isNotEmpty
            ? _descriptionController.text.trim()
            : null,
        address: _addressController.text.trim(),
        latitude: _selectedLocation?.latitude,
        longitude: _selectedLocation?.longitude,
        amenities: _selectedAmenities.toList(),
        newImages: _newImages,
        imagesToDelete: _imagesToDelete,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(result['message'] ?? 'Property updated successfully!'),
            backgroundColor: AppColors.primary,
          ),
        );
        Navigator.of(context).pop(true);
      } else {
        _showErrorSnack(
          result['message']?.toString() ?? 'Failed to update property',
        );
      }
    } catch (e) {
      debugPrint('Error updating property: $e');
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
        title: 'Edit Property',
        subtitle: widget.property.title,
        actions: [
          HeaderCircleAction(
            icon: FeatherIcons.check,
            filled: true,
            tooltip: 'Save Changes',
            onPressed: _isLoading ? () {} : _updatePropertyDetails,
          ),
        ],
      ),
      body: Column(
        children: [
          PropertyStudioStepHeader(
            currentStep: _currentStep,
            maxReachableStep: _stepLabels.length - 1,
            stepLabels: _stepLabels,
            title: _stepTitles[_currentStep],
            subtitle: _stepSubtitles[_currentStep],
            onStepTapped: (step) => setState(() => _currentStep = step),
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
        submitLabel: 'Save Changes',
        isLoading: _isLoading,
        onBack: () {
          if (_currentStep > 0) {
            setState(() => _currentStep -= 1);
          }
        },
        onNextOrSubmit: () {
          if (_currentStep < _stepLabels.length - 1) {
            setState(() => _currentStep += 1);
          } else {
            _updatePropertyDetails();
          }
        },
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
                    hintText: 'Enter property title',
                    controller: _titleController,
                  ),
                  const SizedBox(height: 16),
                  LabeledTextField(
                    label: 'Address',
                    hintText: 'Enter property address',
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
                    hintText: 'Enter total area',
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
                    hintText: 'Describe your property',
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
              existingImages: _existingImages,
              newImages: _newImages,
              onAddImages: _pickImages,
              onRemoveExisting: _removeExistingImage,
              onRemoveNew: _removeNewImage,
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
