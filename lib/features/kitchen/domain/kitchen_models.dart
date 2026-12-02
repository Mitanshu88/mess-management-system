class RecipeIngredientInput {
  const RecipeIngredientInput({
    required this.inventoryItemId,
    required this.unitId,
    required this.quantityScaled,
    this.isOptional = false,
  });

  final String inventoryItemId;
  final String unitId;
  final int quantityScaled;
  final bool isOptional;
}

class DishView {
  const DishView({
    required this.id,
    required this.code,
    required this.name,
    required this.categoryName,
    required this.defaultServingQtyScaled,
    required this.currentRecipeId,
    required this.currentRecipeVersion,
    required this.isActive,
  });

  final String id;
  final String code;
  final String name;
  final String categoryName;
  final int defaultServingQtyScaled;
  final String currentRecipeId;
  final int currentRecipeVersion;
  final bool isActive;
}

class DailyMenuItemView {
  const DailyMenuItemView({
    required this.id,
    required this.dishId,
    required this.dishName,
    required this.recipeId,
    required this.recipeVersion,
  });

  final String id;
  final String dishId;
  final String dishName;
  final String recipeId;
  final int recipeVersion;
}

class PreparationIngredientView {
  const PreparationIngredientView({
    required this.id,
    required this.preparationItemId,
    required this.dishName,
    required this.inventoryItemId,
    required this.inventoryItemName,
    this.substitutedFromItemId,
    required this.unitCode,
    required this.estimatedQtyScaled,
    required this.adjustedQtyScaled,
    required this.actualConsumedQtyScaled,
  });

  final String id;
  final String preparationItemId;
  final String dishName;
  final String inventoryItemId;
  final String inventoryItemName;
  final String? substitutedFromItemId;
  final String unitCode;
  final int estimatedQtyScaled;
  final int adjustedQtyScaled;
  final int actualConsumedQtyScaled;
}

class MealPreparationDetail {
  const MealPreparationDetail({
    required this.id,
    required this.mealSessionId,
    required this.status,
    required this.expectedHeadcount,
    required this.adjustedHeadcount,
    required this.ingredients,
  });

  final String id;
  final String mealSessionId;
  final String status;
  final int expectedHeadcount;
  final int adjustedHeadcount;
  final List<PreparationIngredientView> ingredients;
}

class KitchenRequisitionView {
  const KitchenRequisitionView({
    required this.id,
    required this.requisitionNo,
    required this.status,
    required this.itemCount,
    required this.requestedAt,
  });

  final String id;
  final String requisitionNo;
  final String status;
  final int itemCount;
  final DateTime requestedAt;
}
