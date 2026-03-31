const { askGemini } = require("./geminiService");

async function categorizeExpense(description, amount) {
  const prompt = `
    You are a finance assistant. Categorize this expense into one of these categories:
    Food, Transport, Shopping, Health, Entertainment, Bills, Education, Other.
    
    Expense: "${description}"
    Amount: ₹${amount}
    
    Reply with ONLY the category name, nothing else.
  `;

  const category = await askGemini(prompt);
  return category.trim();
}

module.exports = { categorizeExpense };