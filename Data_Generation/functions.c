#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>

#define SAMPLING_RATE 48000
#define FREQ_HZ 60

#define SAMPLE_MAX_VALUE 0x7fffff

typedef unsigned char byte;

// GET TWOS COMPLEMENT returns the two's complement of the input 24-bit
// integer.
int getTwosComplement(int x) {
    // Since INT is a 32-bit value, and the data needs to be formatted as 24-bits,
    // and there is no easily used datatype to accommodate this, we will just assert
    // the 24-bit convention at every operation.

    int y = x & 0xffffff;   // Keep only the bottom 6 nibbles.
    return (~y + 1) & 0xffffff;  // Invert all bits and add 1.
}

// COMPUTE CHECKSUM returns the checksum value for the intel HEX file format,
// computed by taking the two's complement of the LSB of the sum of all the data
// in the line
byte computeChecksum(int x) {
    byte * ptr = (byte *)&x;    // Get the LSB
    return ~(*ptr) + 1;
}

// Sine function
int sine(double sampleTime, int freq_hz, int maximum) {
    return abs(maximum * sin(2 * 3.14 * freq_hz * sampleTime / 1000000));
}

// Piecewise definition of the triangle wave.
int triangle(double sampleTime, int freq_hz, int maximum) {
    int T_us = 1000000 / freq_hz;
    if ((sampleTime <= (double)(T_us / 4)) || ((sampleTime > (double)(3 * T_us / 4)) && (sampleTime <= T_us))) {
        return abs((double)(maximum / (double)(T_us / 4)) * sampleTime);
    }
    else if ((sampleTime > (double)(T_us / 4)) && (sampleTime <= (double)(3 * T_us / 4))) {
        return abs(((double)(-1 * maximum / (double)(T_us / 4)) * sampleTime) + maximum);
    }
}

// Sawtooth wave
int sawTooth(double sampleTime, int freq_hz, int maximum) {
    int T_us = 1000000 / freq_hz;
    return abs(((double)(-2 * maximum / T_us) * sampleTime) + maximum);
}

int main(void) {
    int sinePeriodMicroseconds = 1000000 / FREQ_HZ;
    int samplingPeriodMicroseconds = 1000000 / SAMPLING_RATE;

    int qty_samples = SAMPLING_RATE * sinePeriodMicroseconds / 1000000;

    // fn is a function pointer, which will be changed out over every iteration of the loop.
    // I decided to use a function pointer to have code which is easily parameterized, and
    // because I like function pointers.
    int (*fn)(double, int, int);
    
    char filename[100];

    for (int round = 0; round < 4; round++) {
    
        char functionType[100];

        switch (round)
        {
        case 0:
            // On the first iteration of the loop, produce the sine data.
            strncpy(functionType, "sine", 100);
            fn = &sine;     // When the following code runs, fn will be replaced with sine!
            break;
        case 1:
            // On the second iteration, produce the triangle data.
            strncpy(functionType, "triangle", 100);
            fn = &triangle;
            break;
        case 2:
            // On the third iteration, produce the sawtooth data.
            strncpy(functionType, "sawtooth", 100);
            fn = &sawTooth;
            break;
        default:
            return 0;
        }

        sprintf(filename, "%s_%dHz.hex", functionType, FREQ_HZ);
    
        FILE * fp = fopen(filename, "w");
        
        fprintf(fp, "");    // Clear the contents of the existing file
    
        fclose(fp);
    
        fp = fopen(filename, "a");  // Prepare the file to have content appended to it.

        double sampleTime = 0;

        #pragma region Data Generation

        for (int k = 0; k < qty_samples; k++) {

            // fn is a function pointer corresponding to the current function being evaluated.

            int result = fn(sampleTime, FREQ_HZ, SAMPLE_MAX_VALUE);     // Compute the value of the selected function at the given time

            // The audio codec expects data which is 24 bit PCM, two's complement for negative.
            int processedResult = (k > qty_samples / 2) ? getTwosComplement(result) : result;

            /* Write out the value to a line in the output file. */

            byte bytes[3];
            byte * bptr = (byte *)&processedResult;
            
            for (int m = 0; m < 3; m++) {
                bytes[m] = *bptr++;
            }

            byte * kptr = (byte *)&k;
            byte k0 = *kptr++;
            byte k1 = *kptr++;
            byte k2 = *kptr++;
            byte k3 = *kptr;

            // The format is:
            //  :AABBBBCCD.........DEE
            // Where A is the number of bytes contained in the record,
            // B is the index of the word
            // C is the type of the record (00 for data, 01 for EOF)
            // D.....D is AA bytes of data
            // E is the checksum, computed by adding all bytes in the record, and taking the two's complement of the Least Significant Byte.

            fprintf(fp, ":03%04X00%02X%02X%02X%02X\n", k, bytes[2], bytes[1], bytes[0], computeChecksum(3 + k0 + k1 + k2 + k3 + bytes[2] + bytes[1] + bytes[0]));

            sampleTime += samplingPeriodMicroseconds;
        }

        // Write an EOF record.
        fprintf(fp, ":00000001FF");

        #pragma endregion

        fclose(fp);

        printf("\n\nWrote file %s successfully.\n\n", filename);
    }
}