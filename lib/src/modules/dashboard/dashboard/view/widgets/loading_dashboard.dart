import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/modules/dashboard/dashboard/view/widgets/dashboard_card.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';

import '../../../../../common/colors.dart';

Widget loadingHomePage() => Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade100,
          highlightColor: Colors.grey.shade300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                color: Colors.grey,
                width: 30.w,
                height: 1.5.h,
              ),
              SizedBox(
                height: 2.h,
              ),
              Container(
                color: Colors.grey,
                width: 10.w,
                height: 1.5.h,
              ),
            ],
          ),
        ),
        actions: [
          Shimmer.fromColors(
            baseColor: Colors.grey.shade100,
            highlightColor: Colors.grey.shade300,
            child: Padding(
              padding: EdgeInsets.only(right: 5.w),
              child: Container(
                height: 50,
                padding: const EdgeInsets.all(14),
                width: 50,
                decoration: BoxDecoration(
                  color: AppColors.greyExtremeLight,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          )
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 5.w),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                2.sH(),
                Row(
                  children: [
                    Expanded(
                      child: Shimmer.fromColors(
                        baseColor: Colors.grey.shade100,
                        highlightColor: Colors.grey.shade300,
                        child: Container(
                          height: 8.h,
                          decoration: BoxDecoration(
                            color: AppColors.purple,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    3.sW(),
                    Expanded(
                      child: Shimmer.fromColors(
                        baseColor: Colors.grey.shade100,
                        highlightColor: Colors.grey.shade300,
                        child: Container(
                          height: 8.h,
                          decoration: BoxDecoration(
                            color: AppColors.purple,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                2.2.sH(),
                Shimmer.fromColors(
                  baseColor: Colors.grey.shade100,
                  highlightColor: Colors.grey.shade300,
                  child: Container(
                    height: 16.h,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                2.2.sH(),
                Row(
                  children: [
                    Expanded(
                      child: Shimmer.fromColors(
                        baseColor: Colors.grey.shade100,
                        highlightColor: Colors.grey.shade300,
                        child: DashboardCard(
                          asset: AppAssets.addEstate,
                          color: AppColors.purpleLight,
                          onPressed: null,
                          title: 'Invitations',
                          subTitle: 'View invitation history',
                        ),
                      ),
                    ),
                    3.sW(),
                    Expanded(
                      child: Shimmer.fromColors(
                        baseColor: Colors.grey.shade100,
                        highlightColor: Colors.grey.shade300,
                        child: DashboardCard(
                          asset: AppAssets.addEstate,
                          color: AppColors.purpleLight,
                          onPressed: null,
                          title: 'Invitations',
                          subTitle: 'View invitation history',
                        ),
                      ),
                    ),
                  ],
                ),
                2.2.sH(),
                Row(
                  children: [
                    Expanded(
                      child: Shimmer.fromColors(
                        baseColor: Colors.grey.shade100,
                        highlightColor: Colors.grey.shade300,
                        child: DashboardCard(
                          asset: AppAssets.addEstate,
                          color: AppColors.purpleLight,
                          onPressed: null,
                          title: 'Invitations',
                          subTitle: 'View invitation history',
                        ),
                      ),
                    ),
                    3.sW(),
                    Expanded(
                      child: Shimmer.fromColors(
                        baseColor: Colors.grey.shade100,
                        highlightColor: Colors.grey.shade300,
                        child: DashboardCard(
                          asset: AppAssets.addEstate,
                          color: AppColors.purpleLight,
                          onPressed: null,
                          title: 'Invitations',
                          subTitle: 'View invitation history',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
