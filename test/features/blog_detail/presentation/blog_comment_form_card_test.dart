import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:my_portfolio/core/error/failures.dart';
import 'package:my_portfolio/core/resources/styles/theme.dart';
import 'package:my_portfolio/features/blog_detail/domain/entities/blog_post_entity.dart';
import 'package:my_portfolio/features/blog_detail/domain/usecases/get_blog_post_use_case.dart';
import 'package:my_portfolio/features/blog_detail/presentation/controllers/blog_post_detail_controller.dart';
import 'package:my_portfolio/features/blog_detail/presentation/widgets/blog_comment_form_card.dart';

import '../blog_detail_mocks.mocks.dart';

void main() {
  late BlogPostDetailController controller;
  late MockBlogDetailRepository repo;

  setUp(() {
    repo = MockBlogDetailRepository();
    controller = BlogPostDetailController(
      getBlogPost: GetBlogPostUseCase(repository: repo),
      blogDetailRepository: repo,
      launchService: MockAppLaunchService(),
    );
    addTearDown(controller.dispose);
  });

  // 276 px is the card's content width on a 390 px phone, where the
  // heading row used to overflow by 18 px.
  for (final width in const [276.0, 220.0]) {
    testWidgets('heading fits a $width px wide card', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: kLightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Center(
                child: SizedBox(
                  // Plus the card's own 32 px padding either side.
                  width: width + 64,
                  child: BlogCommentFormCard(controller: controller),
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Leave a Comment'), findsOneWidget);
    });
  }

  testWidgets('a comment that fails to send says so', (tester) async {
    when(
      repo.addComment(
        postId: anyNamed('postId'),
        authorName: anyNamed('authorName'),
        message: anyNamed('message'),
      ),
    ).thenAnswer((_) async => const Left<Failure, void>(NetworkFailure()));
    controller.loadPostCommand.setData(
      BlogPostEntity(
        id: 'post',
        slug: 'post',
        title: 'Post',
        summary: '',
        contentMarkdown: '',
        publishedAt: DateTime(2026),
        updatedAt: DateTime(2026),
        readTimeMinutes: 1,
        tags: const [],
        likeCount: 0,
        commentCount: 0,
        viewCount: 0,
        isLikedByCurrentBrowser: false,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: kLightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BlogCommentFormCard(controller: controller),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).first, 'Jane');
    await tester.enterText(find.byType(TextFormField).last, 'Lovely post');
    await controller.submitComment();
    await tester.pump();

    expect(
      find.text('Please check your connection and try again.'),
      findsOneWidget,
    );
  });
}
