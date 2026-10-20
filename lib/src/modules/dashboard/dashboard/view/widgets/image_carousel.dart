import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:filter_housing_management_app/src/common/model/ads_model.dart';
import 'package:filter_housing_management_app/src/common/widgets/loading_image_widget.dart';
import 'package:filter_housing_management_app/src/modules/ads/controller/ad_controller.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';
import 'package:url_launcher/url_launcher.dart';

class ImageCarousel extends ConsumerWidget {
  const ImageCarousel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adController = ref.read(adControlllerProvider);

    return StreamBuilder(
      stream: adController.adStream,
      builder: (context, snapshot) {
        List<AdsModel> adsList = [];

        if (snapshot.hasData) {
          for (final doc in snapshot.data!.docs) {
            adsList.add(
              AdsModel.fromMap(doc.data() as Map<String, dynamic>),
            );
          }

          final sortedList = adController.sortList(adsList);

          return Visibility(
            visible: sortedList.isNotEmpty,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                2.sH(),
                SizedBox(
                  height: 20.h.clamp(140.0, 220.0),
                  child: CarouselSlider.builder(
                    itemCount: sortedList.length,
                    itemBuilder:
                        (BuildContext context, int index, int pageViewIndex) =>
                            SizedBox(
                      width: double.infinity,
                      child: InkWell(
                        onTap: () async {
                          final launchString =
                              Uri.parse(sortedList[index].adLink);
                          try {
                            if (!await canLaunchUrl(launchString)) {
                              await launchUrl(launchString);
                            }
                          } catch (e) {
                            // ignore: use_build_context_synchronously
                            showErrorSnack(
                                context: context,
                                errorMessage: 'Oops could not open link');
                          }
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: CachedNetworkImage(
                            imageUrl: sortedList.elementAt(index).imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const LoadingImage(),
                            errorWidget: (context, url, error) =>
                                const Icon(Icons.error),
                          ),
                        ),
                      ),
                    ),
                    options: CarouselOptions(
                      viewportFraction: 0.84,
                      enlargeCenterPage: true,
                      autoPlay: true,
                    ),
                  ),
                ),
             
              ],
            ),
          );
        } else {
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: 5.5.w),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          );
        }
      },
    );
  }
}
