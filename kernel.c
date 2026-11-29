long long kernel(const int *data, int n, int threshold)
{
    long long sum = 0;
    for (int i = 0; i < n; i++) {
        if (data[i] >= threshold) {
            sum += data[i];
        }
    }
    return sum;
}
