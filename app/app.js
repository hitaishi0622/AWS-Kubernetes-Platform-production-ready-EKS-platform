const countOutput = document.querySelector("#count");
const incrementButton = document.querySelector("#increment-button");
const resetButton = document.querySelector("#reset-button");

const STORAGE_KEY = "eks-platform-counter";

function readCount() {
  const storedValue = Number.parseInt(localStorage.getItem(STORAGE_KEY), 10);
  return Number.isInteger(storedValue) && storedValue >= 0 ? storedValue : 0;
}

function writeCount(value) {
  localStorage.setItem(STORAGE_KEY, String(value));
  countOutput.textContent = String(value);
}

let count = readCount();
countOutput.textContent = String(count);

incrementButton.addEventListener("click", () => {
  count += 1;
  writeCount(count);
});

resetButton.addEventListener("click", () => {
  count = 0;
  writeCount(count);
});
