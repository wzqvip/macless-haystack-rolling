import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:macless_haystack/accessory/accessory_model.dart';
import 'package:macless_haystack/accessory/accessory_registry.dart';
import 'package:macless_haystack/findMy/find_my_controller.dart';
import 'package:macless_haystack/item_management/accessory_color_input.dart';
import 'package:macless_haystack/item_management/accessory_icon_input.dart';
import 'package:macless_haystack/item_management/accessory_name_input.dart';
import 'package:macless_haystack/deployment/deployment_instructions.dart';

class AccessoryGeneration extends StatefulWidget {
  /// Displays a page to create a new accessory.
  ///
  /// The parameters of the new accessory can be input in text fields.
  const AccessoryGeneration({super.key});
  @override
  State<StatefulWidget> createState() {
    return _AccessoryGenerationState();
  }
}

class _AccessoryGenerationState extends State<AccessoryGeneration> {
  /// Stores the properties of the new accessory.
  Accessory newAccessory = Accessory(
      id: '',
      name: '',
      hashedPublicKey: '',
      datePublished: DateTime.now(),
      hashesWithTS: {},
      locationHistory: [],
      lastBatteryStatus: null,
      additionalKeys: List.empty());

  /// Number of rolling keys to generate for this accessory.
  int keyCount = 1;

  /// Stores the advertisement key of the newly created accessory.
  String? advertisementKey;

  final _formKey = GlobalKey<FormState>();

  /// Creates a new accessory with a new key pair.
  Future<bool> createAccessory(BuildContext context) async {
    if (_formKey.currentState != null) {
      if (_formKey.currentState!.validate()) {
        _formKey.currentState!.save();

        var primaryKeyPair = await FindMyController.generateKeyPair();
        advertisementKey = primaryKeyPair.getBase64AdvertisementKey();
        newAccessory.hashedPublicKey = primaryKeyPair.hashedPublicKey;

        List<String> addKeys = [];
        for (int i = 1; i < keyCount; i++) {
          var additionalKeyPair = await FindMyController.generateKeyPair();
          addKeys.add(additionalKeyPair.hashedPublicKey);
        }
        newAccessory.additionalKeys = addKeys;

        if (context.mounted) {
          AccessoryRegistry accessoryRegistry =
              Provider.of<AccessoryRegistry>(context, listen: false);
          accessoryRegistry.addAccessory(newAccessory);
        }
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create new Accessory'),
      ),
      body: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              AccessoryNameInput(
                onSaved: (name) => setState(() {
                  newAccessory.name = name!;
                }),
              ),
              AccessoryIconInput(
                initialIcon: newAccessory.icon,
                iconString: newAccessory.rawIcon,
                color: newAccessory.color,
                changeListener: (String? selectedIcon) {
                  if (selectedIcon != null) {
                    setState(() {
                      newAccessory.setIcon(selectedIcon);
                    });
                  }
                },
              ),
              AccessoryColorInput(
                color: newAccessory.color,
                changeListener: (Color? selectedColor) {
                  if (selectedColor != null) {
                    setState(() {
                      newAccessory.color = selectedColor;
                    });
                  }
                },
              ),
              ListTile(
                title: Text('Number of Keys (Rolling Keys): $keyCount'),
                subtitle: const Text('Generate multiple keys for rotation/privacy'),
              ),
              Slider(
                value: keyCount.toDouble(),
                min: 1,
                max: 50,
                divisions: 49,
                label: '$keyCount keys',
                onChanged: (double val) {
                  setState(() {
                    keyCount = val.toInt();
                  });
                },
              ),
              SwitchListTile(
                value: newAccessory.isActive,
                title: const Text('Is Active'),
                onChanged: (checked) {
                  setState(() {
                    newAccessory.isActive = checked;
                  });
                },
              ),
              ListTile(
                title: OutlinedButton(
                  child: const Text('Create only'),
                  onPressed: () async {
                    var created = await createAccessory(context);
                    if (created && context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                ),
              ),
              ListTile(
                title: ElevatedButton(
                  child: const Text('Create and Deploy'),
                  onPressed: () async {
                    var created = await createAccessory(context);
                    if (created && context.mounted) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (context) => DeploymentInstructions(
                                  advertisementKey:
                                      advertisementKey ?? '<ADVERTISEMENT_KEY>',
                                )),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
